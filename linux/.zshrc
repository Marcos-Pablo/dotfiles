export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
export ZSH="$HOME/.oh-my-zsh"
export EDITOR="nvim"

plugins=(git zsh-autosuggestions zsh-syntax-highlighting)
source "$ZSH/oh-my-zsh.sh"

# Mise (runtimes + modern CLI tools)
if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate zsh)"
fi

# Starship prompt
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
fi

# Bat
export BAT_THEME="Catppuccin Mocha"
if command -v bat >/dev/null 2>&1; then
  alias cat="bat"
fi

# Eza
if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons=auto --group-directories-first"
  alias la="eza -a --icons=auto --group-directories-first"
  alias ll="eza -lah --icons=auto --group-directories-first --git --no-user --no-permissions"
  alias lt="eza --tree --level=2 --icons=auto --group-directories-first"
fi

# FZF + FD
export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"
export FZF_DEFAULT_OPTS="--multi --color=bg+:#313244,bg:-1,gutter:-1,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a"
export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always --line-range :500 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --level=2 --color=always --icons=always {}'"
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --zsh)"
fi

# Helpers
alias cd..="cd .."
alias git_tree="git log --oneline --decorate --graph --parents"

# Local untracked overrides
[ -f ~/.zshrc.local ] && source ~/.zshrc.local
