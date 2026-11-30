#!/bin/bash
#
# Idempotent setup — run from ~/dotfiles. Works on macOS and on the Ubuntu
# servers (homelab, datadragon2).
#

set -e

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
cd "$DOTFILES"
OS="$(uname)"

# ── Packages ──────────────────────────────────────────────────────────
if [ "$OS" = Darwin ]; then
  if ! command -v brew &>/dev/null; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi

  if [ -f "$DOTFILES/Brewfile" ]; then
    echo "Running brew bundle..."
    brew bundle --file="$DOTFILES/Brewfile"
  fi
elif command -v apt-get &>/dev/null; then
  # What tmux + the nvim config need on a headless server (treesitter builds
  # parsers with a C compiler; pickers use rg/fd). nvim itself is installed
  # separately (official tarball in /opt, linked to /usr/local/bin/nvim).
  pkgs="git curl tmux mosh build-essential ripgrep fd-find unzip"
  if sudo -n true 2>/dev/null; then
    echo "Installing apt packages..."
    sudo apt-get update -qq && sudo apt-get install -y -qq $pkgs >/dev/null
    # nvim-treesitter builds parsers with the tree-sitter CLI, which Ubuntu
    # doesn't package: install the official release binary.
    if ! command -v tree-sitter &>/dev/null; then
      echo "Installing tree-sitter CLI..."
      curl -fsSL https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-x64.gz \
        | gunzip | sudo tee /usr/local/bin/tree-sitter >/dev/null
      sudo chmod +x /usr/local/bin/tree-sitter
    fi
  else
    echo "No passwordless sudo — install these yourself: sudo apt-get install $pkgs"
  fi
fi

# ── Oh My Tmux ────────────────────────────────────────────────────────
if [ ! -d "$HOME/.tmux" ]; then
  echo "Cloning Oh My Tmux..."
  git clone https://github.com/gpakosz/.tmux.git "$HOME/.tmux"
  ln -sf "$HOME/.tmux/.tmux.conf" "$HOME/.tmux.conf"
else
  echo "Oh My Tmux already installed"
fi

# ── Symlinks ──────────────────────────────────────────────────────────
echo "Creating symlinks..."
bash "$DOTFILES/link.sh"

# ── Neovim plugins ────────────────────────────────────────────────────
# Mac: sync (updates + rewrites lazy-lock.json). Servers: restore exactly the
# lockfile's versions, so they match the Mac and never dirty the repo.
if command -v nvim &>/dev/null; then
  echo "Syncing Neovim plugins..."
  if [ "$OS" = Darwin ]; then
    nvim --headless "+Lazy! sync" +qa
  else
    nvim --headless "+Lazy! restore" +qa
  fi
fi

# ── Mac only: default shell + launchd agents ──────────────────────────
if [ "$OS" = Darwin ]; then
  if [ "$SHELL" != "$(which zsh)" ]; then
    echo "Setting zsh as default shell..."
    chsh -s "$(which zsh)"
  fi

  echo "Starting launchd agents..."
  for PLIST_SRC in "$DOTFILES"/launchd/*.plist; do
    PLIST_DEST="$HOME/Library/LaunchAgents/$(basename "$PLIST_SRC")"
    if [ ! -f "$PLIST_DEST" ] || ! cmp -s "$PLIST_SRC" "$PLIST_DEST"; then
      cp "$PLIST_SRC" "$PLIST_DEST"
      launchctl unload "$PLIST_DEST" 2>/dev/null || true
      launchctl load "$PLIST_DEST"
      echo "$(basename "$PLIST_SRC" .plist) loaded"
    fi
  done
fi

echo ""
echo "Setup complete ($OS)."
