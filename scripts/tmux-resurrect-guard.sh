# Sourced by tmux-resurrect before it points last at the new layout.
local candidate="$1" last="${1%/*}/last" protect_backup=0
if ! show_output && [[ -s "$last" ]]; then
    protect_backup=1
fi

# Don't save sidekick.nvim's own sessions ("claude <hex>", "codex <hex>").
# Restored, they are bare shells, and sidekick's `tmux new -A` then attaches to
# them instead of starting the CLI with its env (e.g. no alternate screen).
awk -F '\t' '!(($1 == "pane" || $1 == "window" || $1 == "grouped_session") &&
    $2 ~ /^(claude|codex) [0-9a-f]+$/)' "$candidate" > "$candidate.tmp" &&
    mv -f -- "$candidate.tmp" "$candidate"

if awk -F '\t' -v home="$HOME" -v protect_backup="$protect_backup" '
    $1 == "pane" {
        panes++
        shell = $10
        startup_pane = $2 == "0" && $8 == ":" home && $11 == ":" &&
            shell ~ /^(sh|bash|zsh|fish|dash|ksh|tcsh|csh)$/
    }
    $1 == "window" {
        windows++
        window_name = $4
        automatic_window = $2 == "0" && ($8 == ":" || $8 == "on")
    }
    $1 == "state" { state = 1 }
    $1 == "grouped_session" { grouped = 1 }
    END {
        startup = panes == 1 && windows == 1 && !grouped && startup_pane &&
            automatic_window && window_name == ":" shell
        exit (!panes || !windows || !state || (protect_backup && startup))
    }
' "$candidate"; then
    return 0
fi

[[ "$candidate" -ef "$last" ]] || rm -f -- "$candidate"
if show_output; then
    stop_spinner
    wait "$SPINNER_PID"
    display_message "Tmux save skipped: incomplete layout"
fi
exit 0
