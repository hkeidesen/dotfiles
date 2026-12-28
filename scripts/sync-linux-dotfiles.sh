#!/bin/bash
# Run from the user's crontab on Ubuntu.
set -euo pipefail
export PATH=/usr/local/bin:/usr/bin:/bin GIT_TERMINAL_PROMPT=0

fail() {
    printf 'dotfiles sync: %s\n' "$*" >&2
    exit 1
}

state=${XDG_STATE_HOME:-"$HOME/.local/state"}/dotfiles-sync
mkdir -p "$state"
exec 9>"$state/lock"
flock -n -E 75 9 || {
    status=$?
    [[ $status == 75 ]] && exit 0
    exit "$status"
}

cd "$HOME/dotfiles"
[[ $(git symbolic-ref -q --short HEAD) == main ]] || fail "expected main"
changes=$(git status --porcelain --untracked-files=all)
[[ -z $changes ]] || fail "local changes in $PWD"

git fetch --quiet --no-tags origin refs/heads/main
current=$(git rev-parse HEAD)
target=$(git rev-parse FETCH_HEAD)
pending=$state/tmux-pending

if [[ $current != "$target" ]]; then
    git merge-base --is-ancestor "$current" "$target" ||
        fail "local commits or divergent history in $PWD"
    if pgrep -u "$(id -u)" -x nvim >/dev/null; then
        printf 'dotfiles sync: deferred until Neovim exits\n'
        exit 0
    else
        [[ $? == 1 ]] || fail "could not check for Neovim"
    fi

    # Record the old revision before merging so a failed reload can be retried.
    if [[ ! -f $pending ]]; then
        printf '%s\n' "$current" > "$pending"
    fi
    git merge --quiet --ff-only --no-overwrite-ignore "$target"
    printf 'dotfiles sync: updated %s to %s\n' "$current" "$target"
fi

[[ -f $pending ]] || exit 0
previous=$(<"$pending")
config=$HOME/.tmux.conf.local
if [[ -L $config && $config -ef tmux.conf.local ]] && tmux has-session 2>/dev/null; then
    if ! git diff --quiet "$previous" HEAD -- tmux.conf.local; then
        tmux source-file "$config" || fail "tmux reload failed, will retry"
        printf 'dotfiles sync: reloaded tmux configuration\n'
    fi
fi
rm "$pending"
