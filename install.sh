#!/usr/bin/env bash
set -euo pipefail

# Cross-platform dotfiles installer for macOS and Linux / WSL.
# Usage: ./install.sh [--dry-run]

DRY_RUN=false
for arg in "$@"; do
  case "$arg" in
    --dry-run|-n) DRY_RUN=true ;;
    -h|--help)
      echo "Usage: ./install.sh [--dry-run]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
BACKED_UP=false

case "$(uname -s)" in
  Darwin) OS_DIR="macos" ;;
  Linux)  OS_DIR="linux" ;;
  *)
    echo "Unsupported OS: $(uname -s)" >&2
    exit 1
    ;;
esac

IS_WSL=false
if [[ "$OS_DIR" == "linux" ]] && grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null; then
  IS_WSL=true
fi

echo "Dotfiles: $DOTFILES_DIR"
echo "Platform: $OS_DIR$( $IS_WSL && echo ' (WSL)' || true )"
$DRY_RUN && echo "Mode:     dry-run (no changes will be made)"
echo ""

link_path() {
  local src="$1"
  local dst="$2"

  if [[ ! -e "$src" ]]; then
    echo "skip    $dst (missing source: $src)"
    return
  fi

  # Already linked to the exact target?
  if [[ -L "$dst" ]] && [[ "$(readlink "$dst")" == "$src" ]]; then
    echo "ok      $dst -> $src"
    return
  fi

  if $DRY_RUN; then
    if [[ -e "$dst" || -L "$dst" ]]; then
      echo "backup  $dst -> $BACKUP_DIR/"
    fi
    echo "link    $dst -> $src"
    return
  fi

  mkdir -p "$(dirname "$dst")"

  if [[ -e "$dst" || -L "$dst" ]]; then
    local rel="${dst#"$HOME"/}"
    local backup_target="$BACKUP_DIR/$rel"
    mkdir -p "$(dirname "$backup_target")"
    mv "$dst" "$backup_target"
    BACKED_UP=true
    echo "backup  $dst -> $backup_target"
  fi

  ln -s "$src" "$dst"
  echo "link    $dst -> $src"
}

# Shared configs
link_path "$DOTFILES_DIR/shared/nvim"          "$HOME/.config/nvim"
link_path "$DOTFILES_DIR/shared/rex"           "$HOME/.config/rex"
link_path "$DOTFILES_DIR/shared/starship.toml" "$HOME/.config/starship.toml"
link_path "$DOTFILES_DIR/shared/bat/themes"    "$HOME/.config/bat/themes"
link_path "$DOTFILES_DIR/shared/yazi"          "$HOME/.config/yazi"
link_path "$DOTFILES_DIR/shared/hunk"          "$HOME/.config/hunk"

# OS-specific configs (macos/ or linux/)
link_path "$DOTFILES_DIR/$OS_DIR/.zshrc"           "$HOME/.zshrc"
link_path "$DOTFILES_DIR/$OS_DIR/mise/config.toml" "$HOME/.config/mise/config.toml"

# WSL clipboard bridge: symlink Windows Neovim's win32yank.exe if available
if $IS_WSL && [[ -f "/mnt/c/Program Files/Neovim/bin/win32yank.exe" ]]; then
  link_path "/mnt/c/Program Files/Neovim/bin/win32yank.exe" "$HOME/.local/bin/win32yank.exe"
fi

# Rebuild bat theme cache so custom Catppuccin/Tokyo Night themes are available
if ! $DRY_RUN && command -v bat >/dev/null 2>&1; then
  bat cache --build >/dev/null 2>&1 || true
  echo "cache   rebuilt bat theme cache"
fi

echo ""
if $BACKED_UP; then
  echo "Previous configs backed up to: $BACKUP_DIR"
fi
echo "Done."
