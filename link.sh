#!/bin/bash
#
# Symlink dotfiles into $HOME. Idempotent; works on the Mac and the Linux
# servers (homelab, datadragon2). Never overwrites: if a real file/folder is in
# the way it is skipped with a warning (move it away, then re-run).
#

set -e

DOTFILES="$(cd "$(dirname "$0")" && pwd)"

link() {  # link <path in repo> <path under $HOME>
  local src="$DOTFILES/$1" dest="$HOME/$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    return
  fi
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    echo "⚠️  Skipped $dest: a real file/folder is there"
    return
  fi
  mkdir -p "$(dirname "$dest")"
  ln -sfn "$src" "$dest"
  echo "✅ Linked $dest → $src"
}

# ── Everywhere ────────────────────────────────────────────────────────
link tmux.conf.local .tmux.conf.local
link nvim .config/nvim

# ── Mac only ──────────────────────────────────────────────────────────
if [ "$(uname)" = Darwin ]; then
  link zshrc .zshrc
  link zprofile .zprofile
  link wezterm.lua .wezterm.lua
  link gitconfig .gitconfig
  link gitignore_global .gitignore
  link starship.toml .config/starship.toml
  link espanso.yml .config/espanso/match/base.yml
  link yabairc .yabairc
  link skhdrc .skhdrc
  link Brewfile Brewfile
  link restart-wm.sh restart-wm.sh

  link btop .config/btop
  link sketchybar .config/sketchybar
  link karabiner .config/karabiner
  link lnav .config/lnav
  link gh .config/gh
  link raycast .config/raycast
  link broot .config/broot
  link config/atuin .config/atuin
fi
