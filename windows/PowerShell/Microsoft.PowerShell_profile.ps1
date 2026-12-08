# =============================================================================
# PowerShell 7 Profile ($PROFILE)
# =============================================================================

# Use UTF-8 for console input/output so symbols, icons, and emojis render cleanly
[Console]::InputEncoding  = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding           = [System.Text.Encoding]::UTF8

# Ensure PATH includes any newly installed Machine/User tools while keeping REX_BIN_DIR first
$currentPaths = $env:Path -split ';' | Where-Object { $_ }
foreach ($scope in @('Machine', 'User')) {
    foreach ($p in ([Environment]::GetEnvironmentVariable('Path', $scope) -split ';')) {
        if ($p -and ($currentPaths -notcontains $p)) {
            $currentPaths += $p
        }
    }
}
if ($env:REX_BIN_DIR) {
    $currentPaths = @($env:REX_BIN_DIR) + ($currentPaths | Where-Object { $_ -ne $env:REX_BIN_DIR })
}
$env:Path = $currentPaths -join ';'

# -----------------------------------------------------------------------------
# 0. Starship Prompt
# -----------------------------------------------------------------------------
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
}

# -----------------------------------------------------------------------------
# 1. PSReadLine (zsh-style autosuggestions, menu completion, history search)
# -----------------------------------------------------------------------------
if ($host.Name -eq 'ConsoleHost' -and -not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource HistoryAndPlugin
    Set-PSReadLineOption -PredictionViewStyle InlineView
    Set-PSReadLineOption -BellStyle None

    # Interactive Tab completion menu (like zsh)
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete

    # Prefix history search with Up / Down arrows
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
}

# -----------------------------------------------------------------------------
# 2. Rex CLI Tab Completion
# -----------------------------------------------------------------------------
$rexCompletionFile = Join-Path $PSScriptRoot "rex-completion.ps1"
if (Test-Path $rexCompletionFile) {
    . $rexCompletionFile
} elseif (Get-Command rex -ErrorAction SilentlyContinue) {
    rex completion powershell | Out-String | Invoke-Expression
}

# -----------------------------------------------------------------------------
# 3. macOS / Unix Muscle-Memory Helpers
# -----------------------------------------------------------------------------

# 'which <cmd>' -> shows the path of an executable
function which ($command) {
    Get-Command -Name $command -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue
}

# 'touch <file>' -> creates an empty file or updates its timestamp
function touch ($file) {
    if (Test-Path $file) {
        (Get-Item $file).LastWriteTime = Get-Date
    } else {
        New-Item -ItemType File -Path $file | Out-Null
    }
}

# 'll' and 'la' -> quick directory listings (eza if installed, fallback to Get-ChildItem)
if (Get-Command eza -ErrorAction SilentlyContinue) {
    Remove-Item Alias:ls -Force -ErrorAction SilentlyContinue
    function ls { eza --icons=auto --group-directories-first @args }
    function la { eza -a --icons=auto --group-directories-first @args }
    function ll { eza -lah --icons=auto --group-directories-first --git --no-user --no-permissions @args }
    function lt { eza --tree --level=2 --icons=auto --group-directories-first @args }
} else {
    function ll ($path = ".") { Get-ChildItem -Path $path }
    function la ($path = ".") { Get-ChildItem -Path $path -Force }
}

# 'cat' -> bat (syntax-highlighted file viewer)
$env:BAT_THEME = "Catppuccin Mocha"
if (Get-Command bat -ErrorAction SilentlyContinue) {
    Remove-Item Alias:cat -Force -ErrorAction SilentlyContinue
    function cat { bat @args }
}

# -----------------------------------------------------------------------------
# 4. FZF + FD (Catppuccin Mocha theme, bat/eza previews, Ctrl+T / Ctrl+R / Alt+C)
# -----------------------------------------------------------------------------
$env:FZF_DEFAULT_OPTS    = "--multi --color=bg+:#313244,bg:-1,gutter:-1,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a"
$env:FZF_DEFAULT_COMMAND = "fd --hidden --strip-cwd-prefix --exclude .git"
$env:FZF_CTRL_T_COMMAND  = $env:FZF_DEFAULT_COMMAND
$env:FZF_CTRL_T_OPTS     = '--preview "bat -n --color=always --line-range :500 {}"'
$env:FZF_ALT_C_COMMAND   = "fd --type=d --hidden --strip-cwd-prefix --exclude .git"
$env:FZF_ALT_C_OPTS      = '--preview "eza --tree --level=2 --color=always --icons=always {}"'

if ($host.Name -eq 'ConsoleHost' -and -not [Console]::IsOutputRedirected) {
    if (Get-Module -ListAvailable -Name PSFzf) {
        Import-Module PSFzf
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
    }
}

# 'open <target>' -> opens folder in Explorer or file/URL in default app (like macOS 'open')
function open ($target = ".") { Invoke-Item $target }

# 'git_tree' -> compact git graph log
function git_tree { git log --oneline --decorate --graph --parents @args }

# 'wslctl' (alias: 'ws') -> check Ubuntu WSL status / RAM and spin up or shut down
function wslctl {
    param(
        [ValidateSet('', 'status', 'up', 'down', 'shell')]
        [string]$Action = ''
    )

    $distro = 'Ubuntu-26.04'

    $getState = {
        $prevUtf8 = $env:WSL_UTF8
        $env:WSL_UTF8 = '1'
        try {
            $lines = & wsl.exe --list --verbose 2>$null
        } finally {
            $env:WSL_UTF8 = $prevUtf8
        }
        $clean = ($lines -join "`n") -replace "`0", ''
        foreach ($line in ($clean -split "`r?`n")) {
            if ($line -match "^\s*\*?\s*$([regex]::Escape($distro))\s+(\S+)\s+(\d+)") {
                return $Matches[1]
            }
        }
        return 'NotFound'
    }

    $getRamText = {
        $proc = Get-Process -Name 'vmmemWSL', 'vmmem' -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $proc) { return $null }
        $mb = [math]::Round($proc.WorkingSet64 / 1MB)
        if ($mb -ge 1024) { return "{0:N1} GB" -f ($mb / 1024) }
        return "$mb MB"
    }

    $state = & $getState
    $ram = & $getRamText

    $printStatus = {
        param($st, $r)
        if ($st -eq 'Running') {
            $ramInfo = if ($r) { " (vmmemWSL: $r)" } else { '' }
            Write-Host "● $distro is " -NoNewline -ForegroundColor Green
            Write-Host "Running$ramInfo" -ForegroundColor White
        } else {
            Write-Host "○ $distro is " -NoNewline -ForegroundColor DarkGray
            Write-Host "$st" -ForegroundColor Yellow
        }
    }

    if ($Action -eq 'status') {
        & $printStatus $state $ram
        return
    }

    if ($Action -eq 'up') {
        if ($state -eq 'Running') {
            & $printStatus $state $ram
            return
        }
        Write-Host "Starting $distro (SSH + Rex)..." -ForegroundColor Cyan
        # Keep a silent WSL handle open so WSL doesn't auto-stop after ~8s while Rex connects over SSH
        Start-Process -WindowStyle Hidden -FilePath 'wsl.exe' -ArgumentList @('-d', $distro, '--cd', '~', '--', 'sleep', 'infinity')
        for ($i = 0; $i -lt 30; $i++) {
            try {
                $tcp = [System.Net.Sockets.TcpClient]::new()
                $tcp.Connect('127.0.0.1', 2222)
                $tcp.Close()
                break
            } catch {
                Start-Sleep -Milliseconds 200
            }
        }
        & $printStatus (& $getState) (& $getRamText)
        return
    }

    if ($Action -eq 'down') {
        Write-Host "Shutting down WSL..." -ForegroundColor Yellow
        & wsl.exe --shutdown
        Start-Sleep -Milliseconds 300
        & $printStatus (& $getState) (& $getRamText)
        return
    }

    if ($Action -eq 'shell') {
        & wsl.exe -d $distro --cd ~
        return
    }

    # Interactive prompt when called with no arguments
    & $printStatus $state $ram
    if ($state -eq 'Running') {
        $choice = Read-Host "Action: [d] Shut down WSL  [s] Open shell  [Enter] Cancel"
        switch ($choice.ToLower().Trim()) {
            'd' { wslctl down }
            's' { wslctl shell }
        }
    } else {
        $choice = Read-Host "Action: [u] Spin up WSL (SSH + Rex)  [s] Open shell  [Enter] Cancel"
        switch ($choice.ToLower().Trim()) {
            'u' { wslctl up }
            's' { wslctl shell }
        }
    }
}
Set-Alias -Name ws -Value wslctl

# -----------------------------------------------------------------------------
# 5. Mise (Runtime & tool version manager)
# -----------------------------------------------------------------------------
if (Get-Command mise -ErrorAction SilentlyContinue) {
    mise activate pwsh | Out-String | Invoke-Expression
}
