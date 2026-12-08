<#
.SYNOPSIS
    Cross-platform dotfiles installer for Windows (shared/ + windows/).
.DESCRIPTION
    Links shared and Windows-specific configs into their native locations.
    Uses SymbolicLinks when permitted (Developer Mode / Administrator), and
    falls back cleanly to NTFS Junctions (directories) and HardLinks (files)
    when running unprivileged. Existing configs are safely backed up first.
.EXAMPLE
    .\install.ps1
    .\install.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$DotfilesDir = $PSScriptRoot
$Timestamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
$BackupDir   = Join-Path $HOME ".dotfiles-backup\$Timestamp"
$script:BackedUp = $false
$script:LockedPaths = @()

# Detect whether unprivileged SymbolicLink creation is available
$CanSymlink = $false
try {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )
    $devMode = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' -ErrorAction SilentlyContinue).AllowDevelopmentWithoutDevLicense
    $CanSymlink = $isAdmin -or ($devMode -eq 1)
} catch {
    $CanSymlink = $false
}

Write-Host "Dotfiles: $DotfilesDir"
Write-Host "Platform: windows (link mode: $(if ($CanSymlink) { 'SymbolicLink' } else { 'Junction / HardLink' }))"
if ($DryRun) { Write-Host "Mode:     dry-run (no changes will be made)" }
Write-Host ""

function Test-AlreadyLinked {
    param(
        [string]$Source,
        [string]$Dest
    )
    if (-not (Test-Path -LiteralPath $Dest)) { return $false }

    $item = Get-Item -LiteralPath $Dest -Force
    $normSrc = [System.IO.Path]::GetFullPath($Source).TrimEnd('\')

    if ($item.LinkType -in @('SymbolicLink', 'Junction')) {
        foreach ($t in @($item.Target)) {
            if ($t) {
                $cleanT = $t -replace '^\\\?\?\\', ''
                if ([System.IO.Path]::GetFullPath($cleanT).TrimEnd('\') -ieq $normSrc) {
                    return $true
                }
            }
        }
    }

    if ($item.LinkType -eq 'HardLink') {
        $srcNoDrive = $normSrc -replace '^[A-Za-z]:', ''
        $links = & fsutil hardlink list $Dest 2>$null
        foreach ($l in $links) {
            if ($l -and ($l.Trim() -ieq $srcNoDrive)) {
                return $true
            }
        }
    }

    return $false
}

function Backup-Existing {
    param([string]$Dest)

    $rel = $Dest
    if ($rel.StartsWith($HOME, [System.StringComparison]::OrdinalIgnoreCase)) {
        $rel = $rel.Substring($HOME.Length).TrimStart('\')
    } else {
        $rel = $rel -replace '[:\\]', '_'
    }
    $backupTarget = Join-Path $BackupDir $rel
    $backupParent = Split-Path -Parent $backupTarget

    if ($DryRun) {
        Write-Host "backup  $Dest -> $backupTarget"
        return
    }

    New-Item -ItemType Directory -Force -Path $backupParent | Out-Null

    # If Dest is a Junction/SymbolicLink pointing elsewhere, remove the link instead of moving target contents
    $item = Get-Item -LiteralPath $Dest -Force
    if ($item.LinkType -in @('SymbolicLink', 'Junction')) {
        $item.Delete()
        Write-Host "unlink  $Dest (repointing stale link)"
        return
    }

    Move-Item -LiteralPath $Dest -Destination $backupTarget -Force
    $script:BackedUp = $true
    Write-Host "backup  $Dest -> $backupTarget"
}

function Link-Path {
    param(
        [string]$Source,
        [string]$Dest
    )

    if (-not (Test-Path -LiteralPath $Source)) {
        Write-Host "skip    $Dest (missing source: $Source)"
        return
    }

    if (Test-AlreadyLinked -Source $Source -Dest $Dest) {
        Write-Host "ok      $Dest -> $Source"
        return
    }

    $isDir = Test-Path -LiteralPath $Source -PathType Container

    if (Test-Path -LiteralPath $Dest) {
        try {
            Backup-Existing -Dest $Dest
        } catch {
            $script:LockedPaths += $Dest
            Write-Host "locked  $Dest (in use by another process — close/cd out of it and re-run .\install.ps1)" -ForegroundColor Yellow
            return
        }
    }

    if ($DryRun) {
        $kind = if ($CanSymlink) { 'symlink' } elseif ($isDir) { 'junction' } else { 'hardlink' }
        Write-Host "$kind  $Dest -> $Source"
        return
    }

    $parent = Split-Path -Parent $Dest
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }

    if ($CanSymlink) {
        New-Item -ItemType SymbolicLink -Path $Dest -Target $Source | Out-Null
        Write-Host "symlink $Dest -> $Source"
        return
    }

    if ($isDir) {
        New-Item -ItemType Junction -Path $Dest -Target $Source | Out-Null
        Write-Host "junct   $Dest -> $Source"
        return
    }

    try {
        New-Item -ItemType HardLink -Path $Dest -Target $Source | Out-Null
        Write-Host "hlink   $Dest -> $Source"
    } catch {
        Copy-Item -LiteralPath $Source -Destination $Dest -Force
        Write-Host "copy    $Dest <- $Source (hardlink unavailable: $($_.Exception.Message))" -ForegroundColor Yellow
    }
}

$DocsDir = [Environment]::GetFolderPath('MyDocuments')

# Shared configs
Link-Path (Join-Path $DotfilesDir 'shared\nvim')          (Join-Path $env:LOCALAPPDATA 'nvim')
Link-Path (Join-Path $DotfilesDir 'shared\rex')           (Join-Path $env:APPDATA 'rex')
Link-Path (Join-Path $DotfilesDir 'shared\starship.toml') (Join-Path $HOME '.config\starship.toml')
Link-Path (Join-Path $DotfilesDir 'shared\bat\themes')    (Join-Path $env:APPDATA 'bat\themes')
Link-Path (Join-Path $DotfilesDir 'shared\yazi')          (Join-Path $env:APPDATA 'yazi\config')
Link-Path (Join-Path $DotfilesDir 'shared\hunk')          (Join-Path $HOME '.config\hunk')

# Windows-specific configs
Link-Path (Join-Path $DotfilesDir 'windows\PowerShell\Microsoft.PowerShell_profile.ps1') (Join-Path $DocsDir 'PowerShell\Microsoft.PowerShell_profile.ps1')
Link-Path (Join-Path $DotfilesDir 'windows\mise\config.toml')                            (Join-Path $HOME '.config\mise\config.toml')
Link-Path (Join-Path $DotfilesDir 'windows\.wslconfig')                                  (Join-Path $HOME '.wslconfig')

# Rebuild bat theme cache if bat is installed
if (-not $DryRun -and (Get-Command bat -ErrorAction SilentlyContinue)) {
    & bat cache --build 2>$null | Out-Null
    Write-Host "cache   rebuilt bat theme cache"
}

Write-Host ""
if ($script:BackedUp) {
    Write-Host "Previous configs backed up to: $BackupDir"
}
if ($script:LockedPaths.Count -gt 0) {
    Write-Host "Skipped locked paths (re-run .\install.ps1 after closing/leaving them):" -ForegroundColor Yellow
    $script:LockedPaths | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
}
Write-Host "Done."
