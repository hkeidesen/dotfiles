#!/bin/bash
#
# Turn an Ubuntu server into a dev machine like the Mac: zsh + Oh My Zsh, the
# Brewfile.linux tools, Go, Node and the shell/git config. Idempotent. Run
# setup.sh first; it covers tmux and Neovim.
#
# Opt-in per machine: setup.sh and link.sh alone never do any of this.
#

set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
[ "$(uname)" = Linux ] || { echo "Linux only — use setup.sh on the Mac"; exit 1; }

# ── apt ───────────────────────────────────────────────────────────────
# NEEDRESTART_SUSPEND: never restart running services (docker!) from here.
echo "Installing apt packages..."
sudo apt-get update -qq
sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_SUSPEND=1 \
  apt-get install -y -qq --no-upgrade zsh python3-venv locales build-essential procps curl file git >/dev/null
# zshrc sets en_US.UTF-8; servers only ship C.UTF-8.
locale -a | grep -qi '^en_US.utf8$' || sudo locale-gen en_US.UTF-8

# ── Homebrew ──────────────────────────────────────────────────────────
BREW=/home/linuxbrew/.linuxbrew/bin/brew
if [ ! -x "$BREW" ]; then
  echo "Installing Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$("$BREW" shellenv bash)"
brew bundle --file="$DOTFILES/Brewfile.linux"

# ── Node (nvm, loaded by zshrc) ───────────────────────────────────────
export NVM_DIR="$HOME/.nvm"
if [ ! -d "$NVM_DIR" ]; then
  git clone -q --depth 1 --branch v0.42.0 -c advice.detachedHead=false https://github.com/nvm-sh/nvm.git "$NVM_DIR"
fi
set +u # nvm is not nounset-safe
. "$NVM_DIR/nvm.sh" --no-use
[ "$(nvm version 'lts/*')" != N/A ] || nvm install --lts
nvm use --lts >/dev/null
set -u
command -v yarn >/dev/null && command -v pnpm >/dev/null || npm install -g yarn pnpm

# ── Go tools (same list as Brewfile) ──────────────────────────────────
# golangci-lint comes from brew: upstream advises against `go install`.
echo "Installing Go tools..."
install_go_tool() {
  [ -x "$HOME/go/bin/$(basename "$1")" ] || go install "$1@latest" || echo "⚠️  $1 failed"
}
export -f install_go_tool
sed -n 's/^go "\(.*\)"$/\1/p' "$DOTFILES/Brewfile" | grep -v golangci-lint |
  xargs -P 3 -I{} bash -c 'install_go_tool "$1"' _ {}

# ── Oh My Zsh + the plugins zshrc lists ───────────────────────────────
clone() { [ -d "$2" ] || git clone -q --depth 1 "$1" "$2"; }
clone https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
P="$HOME/.oh-my-zsh/custom/plugins"
clone https://github.com/zsh-users/zsh-autosuggestions "$P/zsh-autosuggestions"
clone https://github.com/zsh-users/zsh-syntax-highlighting "$P/zsh-syntax-highlighting"
clone https://github.com/MichaelAquilina/zsh-autoswitch-virtualenv "$P/autoswitch_virtualenv"

# ── Config ────────────────────────────────────────────────────────────
bash "$DOTFILES/link.sh" --dev
# The `br` shell function, which zshrc sources from here.
mkdir -p "$HOME/.config/broot/launcher/zsh"
broot --print-shell-function zsh > "$HOME/.config/broot/launcher/zsh/br"
broot --set-install-state installed

# gitconfig hardcodes the Mac's keychain and gh path, so include it and replace
# the credential helpers. An empty helper clears the ones set before it.
if [ ! -e "$HOME/.gitconfig" ]; then
  cat > "$HOME/.gitconfig" <<'GIT'
[include]
	path = ~/dotfiles/gitconfig
[credential]
	helper =
[credential "https://github.com"]
	helper =
	helper = !/home/linuxbrew/.linuxbrew/bin/gh auth git-credential
[credential "https://gist.github.com"]
	helper =
	helper = !/home/linuxbrew/.linuxbrew/bin/gh auth git-credential
GIT
fi

echo
echo "Done. Make zsh the login shell with: sudo chsh -s /usr/bin/zsh $USER"
echo "Log in to GitHub with:               env -u GH_TOKEN gh auth login"
