# dotfiles

Cross-platform personal configuration for **macOS**, **Linux / WSL**, and **Windows**.

## Structure

```text
dotfiles/
├── shared/          # Linked on every OS
│   ├── nvim/        # Neovim 0.12 config (OS-guarded for Windows/Linux/macOS)
│   ├── rex/         # Rex init.lua (Ctrl+hjkl Neovim nav, Ctrl+B tmux prefix) + themes
│   ├── bat/themes/  # Catppuccin & Tokyo Night themes for bat
│   ├── starship.toml
│   ├── yazi/
│   └── hunk/
├── windows/         # Windows-only
│   ├── PowerShell/Microsoft.PowerShell_profile.ps1
│   ├── mise/config.toml
│   └── .wslconfig
├── linux/           # Linux / WSL-only
│   ├── .zshrc
│   └── mise/config.toml
├── macos/           # macOS-only
│   ├── .zshrc
│   └── mise/config.toml
├── optional/        # Preserved for reference / opt-in reuse (not linked by default)
│   ├── ghostty/
│   ├── herdr/
│   ├── tmux/
│   └── claude/
├── install.sh       # macOS & Linux/WSL installer
└── install.ps1      # Windows installer
```

## Installation

Both installers are **idempotent** and back up any existing non-matching files to `~/.dotfiles-backup/<timestamp>/` before linking.

### macOS / Linux / WSL

```bash
git clone git@github.com:Marcos-Pablo/dotfiles.git ~/projects/dotfiles
cd ~/projects/dotfiles
./install.sh --dry-run   # preview changes
./install.sh             # link shared/ + macos/ or linux/
```

On WSL, `install.sh` also symlinks Windows Neovim's `win32yank.exe` into `~/.local/bin/win32yank.exe` so Neovim shares the clipboard with Windows over SSH/Rex.

### Windows (PowerShell)

```powershell
git clone git@github.com:Marcos-Pablo/dotfiles.git C:\projects\dotfiles
cd C:\projects\dotfiles
.\install.ps1 -DryRun    # preview changes
.\install.ps1            # link shared/ + windows/
```

When running without Developer Mode or Administrator privileges, `install.ps1` automatically uses NTFS Junctions for directories and HardLinks for files.
