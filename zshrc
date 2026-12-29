# ──────────────────────────────────────────────────────────────────────────────
#                      ZSH CONFIG WITH QoL IMPROVEMENTS
# ──────────────────────────────────────────────────────────────────────────────

# Uncomment both lines to measure startup time:
# zmodload zsh/zprof

# ------------------------------------------------------------------------------
# 1) PATH setup
# ------------------------------------------------------------------------------
# Shared with the Linux dev machines (setup-dev-linux.sh); OS differences are
# guarded with $OSTYPE.
if [[ $OSTYPE == darwin* ]]; then
  export PATH="/opt/homebrew/bin:$PATH"
  export PATH="/opt/homebrew/opt/python@3.13/libexec/bin:$PATH"
else
  [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]] && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv zsh)"
  export PATH="/home/linuxbrew/.linuxbrew/opt/python@3.13/libexec/bin:$PATH"
  export PATH="$HOME/.local/bin:$PATH"
fi
export PATH="$PATH:/usr/local/go/bin"
export PATH="$HOME/go/bin:$PATH"
if [[ $OSTYPE == darwin* ]]; then
  export PATH="/Applications/Espanso.app/Contents/MacOS:$PATH"
  export PATH="$PATH:/Users/hans-kristian.norum/.local/bin"
fi
export PATH="$HOME/dotfiles/scripts:$PATH"

# Sensible locale
export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8

# GPG
export GPG_TTY="$(tty)"

# Docker (Colima)
[[ $OSTYPE == darwin* ]] && export CTOP_DOCKER_SOCKET="unix://$HOME/.colima/default/docker.sock"
# Testcontainers ignores Docker contexts; the host comes from ~/.testcontainers.properties
# (colima x86, since SQL Server has no arm64 image). Ryuk mounts the socket from inside
# the VM, where it lives at the standard path, not the macOS one.
export TESTCONTAINERS_DOCKER_SOCKET_OVERRIDE=/var/run/docker.sock

# XDG_RUNTIME_DIR: macOS doesn't set this, so nvim falls back to a long path
# under $TMPDIR (nvim.<username>/<random>/...). Combined with this user's long
# username, that overflows macOS's 104-byte sockaddr_un limit and breaks
# things that create Unix sockets there, e.g. fzf-lua's RPC server
# ("serverstart(): invalid argument"). Point it at a short path instead.
# On Linux systemd sets it, and `systemctl --user` breaks if it is changed.
if [[ $OSTYPE == darwin* ]]; then
  export XDG_RUNTIME_DIR="/tmp/xdg-runtime-$UID"
  mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
fi

# ------------------------------------------------------------------------------
# 2) Anthropic API key (lazy — only loaded when needed)
# ------------------------------------------------------------------------------
# Keys live in the macOS keychain. Elsewhere, skip: exporting them empty would
# be worse than leaving them unset.
if [[ $OSTYPE == darwin* ]]; then
anthropic_api_key() {
  if [[ -z "$ANTHROPIC_API_KEY" ]]; then
    export ANTHROPIC_API_KEY="$(security find-generic-password -a "$USER" -s "anthropic_api_key" -w 2>/dev/null)"
  fi
}
motion_api_key() {
  if [[ -z "$MOTION_API_KEY" ]]; then
    export MOTION_API_KEY="$(security find-generic-password -a "$USER" -s "motion_api_key" -w 2>/dev/null)"
  fi
}
# Google Ads MCP: developer token from keychain (secret), project id in the clear.
google_ads_dev_token() {
  if [[ -z "$GOOGLE_ADS_DEVELOPER_TOKEN" ]]; then
    export GOOGLE_ADS_DEVELOPER_TOKEN="$(security find-generic-password -a "$USER" -s "google_ads_dev_token" -w 2>/dev/null)"
  fi
}
google_ads_dev_token
export GOOGLE_PROJECT_ID="stemne"
# Hook: load the key before any command that might need it
_maybe_load_api_key() {
  case "$1" in
    claude*|curl*api.anthropic*) anthropic_api_key ;;
  esac
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec _maybe_load_api_key

# Motion key: loaded eagerly at shell startup (always present in the env)
motion_api_key
fi

source "$HOME/dotfiles/scripts/gh-auth.zsh"

# ------------------------------------------------------------------------------
# 3) Oh My Zsh
# ------------------------------------------------------------------------------
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""

# Vi-mode settings (before OMZ sources the plugin)
VI_MODE_SET_CURSOR=true
VI_MODE_RESET_PROMPT_ON_MODE_CHANGE=true

# Plugins — keep syntax-highlighting LAST
plugins=(
  git
  vi-mode
  virtualenv
  z
  fzf
  tmux
  autoswitch_virtualenv
  zsh-autosuggestions
  zsh-syntax-highlighting
)

# Source Oh My Zsh (once!)
source "$ZSH/oh-my-zsh.sh"
export KEYTIMEOUT=1  # 10ms ESC delay for snappy vi-mode switching

# ------------------------------------------------------------------------------
# 4) Prompt — Starship (after OMZ, once)
# ------------------------------------------------------------------------------
command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

# ------------------------------------------------------------------------------
# 5) Node (nvm) — lazy loaded for fast startup
# ------------------------------------------------------------------------------
export NVM_DIR="$HOME/.nvm"

__init_nvm() {
  unset -f __init_nvm nvm node npm npx pnpm
  [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
}

nvm()  { __init_nvm; nvm "$@"; }
node() { __init_nvm; node "$@"; }
npm()  { __init_nvm; npm "$@"; }
npx()  { __init_nvm; npx "$@"; }
pnpm() { __init_nvm; pnpm "$@"; }

# Newest installed Node's bin on PATH without loading nvm, so global npm CLIs
# (ruflo, …) resolve in fresh shells — e.g. each Claude Code command
__nvm_bins=("$NVM_DIR"/versions/node/v*/bin(N/n))
(( ${#__nvm_bins} )) && export PATH="${__nvm_bins[-1]}:$PATH"
unset __nvm_bins

# pnpm global bin dir (pnpm installed via Homebrew, not the standalone
# installer, so `pnpm setup` doesn't work — set this manually instead)
if [[ $OSTYPE == darwin* ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="$HOME/.local/share/pnpm"
fi
export PATH="$PNPM_HOME/bin:$PATH"

# ------------------------------------------------------------------------------
# 6) fzf, zoxide, broot
# ------------------------------------------------------------------------------
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook zsh)"

{ [ -f "$HOME/.config/broot/launcher/zsh/br" ] && source "$HOME/.config/broot/launcher/zsh/br" } || \
  { [ -f "$HOME/.config/broot/launcher/bash/br" ] && source "$HOME/.config/broot/launcher/bash/br" }

# ------------------------------------------------------------------------------
# 7) History
# ------------------------------------------------------------------------------
HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000
SAVEHIST=100000

setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_EXPIRE_DUPS_FIRST
setopt INC_APPEND_HISTORY
setopt SHARE_HISTORY

# Keep likely credentials out of history, including commands pasted without a
# leading space. Prefix any one-off command with a space as a manual escape
# hatch (HIST_IGNORE_SPACE above).
_history_has_sensitive_data() {
  local command=${(L)1}
  case $command in
    *token*|*password*|*passwd*|*secret*|*api_key*|*api-key*|*authorization*|*bearer*|*ghp_*|*github_pat_*|*sk-*)
      return 0
      ;;
  esac
  return 1
}

zshaddhistory() {
  _history_has_sensitive_data "$1" && return 1
  return 0
}

# ------------------------------------------------------------------------------
# 8) Shell behavior
# ------------------------------------------------------------------------------
setopt AUTO_CD
setopt CDABLE_VARS
# INFO: `setopt CORRECT` removed — it silently replaces typed commands with
# zsh's suggested correction when you answer "y", deleting the original from
# history and making it impossible to ↑-edit a failing typo.

# ------------------------------------------------------------------------------
# 9) Completion tweaks
# ------------------------------------------------------------------------------
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*:descriptions' format '%B%d%b'
zstyle ':completion:*:warnings'     format '%B%F{yellow}%d%f%b'
zstyle ':completion:*:options'      description 'describe'

# ------------------------------------------------------------------------------
# 10) Key-bindings (after OMZ so plugins don't override)
# ------------------------------------------------------------------------------
bindkey '^[[A' up-line-or-history
bindkey '^[[B' down-line-or-history
_accept_or_complete() {
  if [[ -n "$POSTDISPLAY" ]]; then
    zle forward-word
  else
    zle expand-or-complete
  fi
}
zle -N _accept_or_complete
bindkey '\t' _accept_or_complete
bindkey '^@' autosuggest-accept

# ------------------------------------------------------------------------------
# 11) Atuin (Ctrl+R session-scoped; ↑ host-scoped — see ~/.config/atuin/config.toml)
# ------------------------------------------------------------------------------
if command -v atuin >/dev/null 2>&1; then
  eval "$(atuin init zsh)"

  # Atuin records commands independently in its SQLite database. Replace its
  # pre-execution hook so rejected shell-history commands never reach Atuin.
  add-zsh-hook -d preexec _atuin_preexec
  _atuin_preexec_filtered() {
    _history_has_sensitive_data "$1" || _atuin_preexec "$1"
  }
  add-zsh-hook preexec _atuin_preexec_filtered
  add-zsh-hook -d zshaddhistory _atuin_zshaddhistory
fi

# ------------------------------------------------------------------------------
# 12) Aliases
# ------------------------------------------------------------------------------
# Git
alias gst='git status'
alias gl='git pull --rebase'
alias gp='git push'
alias ga='git add'
alias gc='git commit'
alias gco='git checkout'
alias glg='git log --graph --oneline --decorate --all'

# Safety
alias rm='rm -i'

# Better tools
command -v lsd >/dev/null 2>&1 && alias ls="lsd"
command -v bat >/dev/null 2>&1 && alias car="bat"

# Docker
alias dps='docker ps'
alias dstop='docker stop'
alias drm='docker rm'
alias ctop='docker run --rm -ti -v /var/run/docker.sock:/var/run/docker.sock quay.io/vektorlab/ctop:latest'

# Misc
alias restart-wm="$HOME/restart-wm.sh"
alias prs='gh pr status'

# Persistent remote shells (attach existing tmux session, else create it).
# mosh survives network drops/roaming; Ctrl-^ . force-quits a dead session.
#   --ssh "-S none": bootstrap on a fresh connection, never a stale ControlMaster
#   --server LC_ALL: hosts only have C.UTF-8, and mosh-server refuses non-UTF-8
_mosh_tmux() { mosh --ssh="ssh -S none" --server="LC_ALL=C.UTF-8 mosh-server" "$1" -- tmux new -A -s main; }
alias hl='_mosh_tmux homelab'
alias dd2='_mosh_tmux datadragon2'
alias dd2s='ssh datadragon2'

# Bring the servers' dotfiles up to date: pull ~/dotfiles from GitHub, re-link,
# reload tmux. Commit + push on the Mac first — the servers pull, they don't sync.
dotsync() {
  [ -n "$(git -C ~/dotfiles log @{u}.. --oneline 2>/dev/null)" ] &&
    echo "⚠️  ~/dotfiles has unpushed commits — the servers won't see them"
  local h
  for h in homelab datadragon2; do
    echo "── $h"
    ssh -o ConnectTimeout=8 "$h" 'git -C ~/dotfiles pull --ff-only -q && ~/dotfiles/link.sh &&
      { tmux source-file ~/.tmux.conf 2>/dev/null || true; } &&
      { ! command -v nvim >/dev/null || nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1; } &&
      git -C ~/dotfiles log --oneline -1'
  done
}

command -v gtimeout >/dev/null 2>&1 && alias timeout="gtimeout"

# ------------------------------------------------------------------------------
# 13) Functions
# ------------------------------------------------------------------------------
# Quick extract
extract() {
  if [ -f "$1" ]; then
    case "$1" in
      *.tar.bz2)   tar xjf "$1"   ;;
      *.tar.gz)    tar xzf "$1"   ;;
      *.bz2)       bunzip2 "$1"   ;;
      *.rar)       unrar x "$1"   ;;
      *.gz)        gunzip "$1"    ;;
      *.tar)       tar xf "$1"    ;;
      *.tbz2)      tar xjf "$1"   ;;
      *.tgz)       tar xzf "$1"   ;;
      *.zip)       unzip "$1"     ;;
      *.Z)         uncompress "$1";;
      *.7z)        7z x "$1"      ;;
      *)           echo "extract: unrecognized archive type: $1" ;;
    esac
  else
    echo "extract: '$1' is not a valid file."
  fi
}

# Devcontainer helper
dc() { devcontainer "$@" --workspace-folder "${PWD}"; }

# ------------------------------------------------------------------------------
# 14) Auto-track dotfiles (yadm) — runs in background, non-blocking
# ------------------------------------------------------------------------------
_auto_track_dotfiles() {
  if [[ -d "$HOME/.local/share/yadm/repo.git" ]]; then
    local unstaged
    unstaged=$(yadm status --porcelain | grep -cE '^\s?[MARD]')
    if (( unstaged > 0 )); then
      yadm add -u && \
      yadm commit -m "Auto-update $(date '+%Y-%m-%d %H:%M')" && \
      yadm push
    fi
  fi
}
# Run in background so it never blocks shell startup
[[ $- == *i* ]] && _auto_track_dotfiles &!

# ------------------------------------------------------------------------------
# 15) Profiling output (uncomment if zprof is enabled above)
# ------------------------------------------------------------------------------
# zprof

[[ $OSTYPE == darwin* ]] && source /Users/hans-kristian.norum/.config/broot/launcher/bash/br

# sentry
[[ $OSTYPE == darwin* ]] && fpath=("/Users/hans-kristian.norum/.local/share/zsh/site-functions" $fpath); if [[ $OSTYPE == darwin* && -o interactive ]]; then if ! (( $+functions[compdef] )); then autoload -Uz compinit; compinit; fi; autoload -Uz _sentry; compdef _sentry sentry; fi
