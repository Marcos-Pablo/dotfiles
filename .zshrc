# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"
export EDITOR="nvim"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# if [ "$TERM_PROGRAM" != "Apple_Terminal" ]; then
#   eval "$(oh-my-posh init zsh --config $HOME/.config/ohmyposh/base.json)"
# fi
eval "$(starship init zsh)"
# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

source $ZSH/oh-my-zsh.sh
 
# ----- Bat (better cat) -----
# BAT_THEME is set by _theme_sync (below) so previews follow light/dark.

alias cat="bat"

# ---- FZF -----

# Set up fzf key bindings and fuzzy completion
eval "$(fzf --zsh)"

export FZF_CTRL_T_OPTS="--preview 'bat -n --color=always --line-range :500 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"

# fzf + bat follow ~/.config/ghostty/theme-active (the same symlink the
# nvim/ghostty/herdr toggle flips). _theme_sync re-checks it before each prompt
# so a toggle is picked up live in already-open shells; it only re-exports when
# the mode actually changes. Dark keeps Catppuccin Mocha; light uses Latte.
# bg:-1 / gutter:-1 = terminal default (transparent), so the fzf popup shows
# Ghostty's backdrop through it in both modes; bg+ stays opaque so the selected
# line remains visible.
_fzf_colors_dark="--color=bg+:#313244,bg:-1,gutter:-1,spinner:#f5e0dc,hl:#f38ba8 --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc --color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 --color=selected-bg:#45475a"
_fzf_colors_light="--color=bg+:#ccd0da,bg:-1,gutter:-1,spinner:#dc8a78,hl:#d20f39 --color=fg:#4c4f69,header:#d20f39,info:#8839ef,pointer:#dc8a78 --color=marker:#7287fd,fg+:#4c4f69,prompt:#8839ef,hl+:#d20f39 --color=selected-bg:#bcc0cc"

_theme_sync() {
  # The symlink basename is the theme id (theme-active -> theme-<id>). Names no
  # longer encode light/dark, so map id -> luminance class explicitly.
  local mode
  case "$(readlink ~/.config/ghostty/theme-active 2>/dev/null)" in
    *rose-pine)             mode=light ;;
    *tokyo-night|*gruvbox)  mode=dark ;;
    *)                      mode=dark ;;
  esac
  [[ "$mode" == "$_THEME_MODE" ]] && return
  _THEME_MODE="$mode"
  if [[ "$mode" == light ]]; then
    export FZF_DEFAULT_OPTS="--multi $_fzf_colors_light"
    export BAT_THEME="Catppuccin Latte"
  else
    export FZF_DEFAULT_OPTS="--multi $_fzf_colors_dark"
    export BAT_THEME="Catppuccin Mocha"
  fi
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _theme_sync
_theme_sync  # apply once at shell startup

# Advanced customization of fzf options via _fzf_comprun function
# - The first argument to the function is the name of the command.
# - You should make sure to pass the rest of the arguments to fzf.
_fzf_comprun() {
  local command=$1
  shift

  case "$command" in
    cd)           fzf --preview 'eza --tree --color=always {} | head -200' "$@" ;;
    export|unset) fzf --preview "eval 'echo $'{}"         "$@" ;;
    ssh)          fzf --preview 'dig {}'                   "$@" ;;
    *)            fzf --preview "bat -n --color=always --line-range :500 {}" "$@" ;;
  esac
}

# -- Use fd instead of fzf --

export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"

# Use fd (https://github.com/sharkdp/fd) for listing path candidates.
# - The first argument to the function ($1) is the base path to start traversal
# - See the source code (completion.{bash,zsh}) for the details.
_fzf_compgen_path() {
  fd --hidden --exclude .git . "$1"
}

# Use fd to generate the list for directory completion
_fzf_compgen_dir() {
  fd --type=d --hidden --exclude .git . "$1"
}


# -- Fzf Git integration -----
source ~/fzf-git.sh/fzf-git.sh

# ---- Eza (better ls) -----

# alias ls="eza --color=always --long --no-git --no-filesize --icons=always --no-time --no-user --no-permissions -la"
alias ls="eza --color=always --no-git --icons=always --no-time -a"
alias lsla="eza -la"

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"


alias del_branches_except_main="git branch | grep -v \"main\" | xargs git branch -D"
alias cd..="cd .."
alias git_tree="git log --oneline --decorate --graph --parents"

# boot.dev
export PATH="$PATH:$HOME/go/bin/"

# ── Personal shell config ─────────────────────────────────────

# Set TMPDIR to a directory in the home folder to avoid permission issues with some tools
export TMPDIR="$HOME/.cache/tmp"

export NODE_OPTIONS=--max-old-space-size=8192 # increase node memory limit

# herdr session switcher: detach the current session with prefix+q, then run
# `hs` to fuzzy-pick and attach to another. (attach must run from a shell, not
# from inside a herdr pane.)
hs() {
  local name
  name=$(herdr session list --json \
    | jq -r '.sessions[] | "\(.name)\t\(.running | if . then "running" else "stopped" end)\(if .default then " ·default" else "" end)"' \
    | fzf --with-nth=1 --delimiter=$'\t' --prompt='herdr ❯ ' --height=40% --reverse) || return
  herdr session attach "${name%%$'\t'*}"
}

# ── mise + local overrides — keep last, after all PATH setup ──
# Node etc. managed by mise (nvm removed).
eval "$(mise activate zsh)"

# Machine-local & company-private config (untracked; not in the repo).
[ -f ~/.zshrc.local ] && source ~/.zshrc.local
