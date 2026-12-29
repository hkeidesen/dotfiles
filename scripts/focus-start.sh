#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Start Focus
# @raycast.mode silent
# @raycast.argument1 { "type": "text", "placeholder": "Goal" }

# Optional parameters:
# @raycast.icon 🎯
# @raycast.packageName Focus

# Documentation:
# @raycast.description Start a 15 min Raycast Focus session + Reduce Interruptions (runs the Shortcut headless)

# Must match duration=900 in the "Start Focus with Reduce Interruptions" Shortcut.
DURATION=900
PIDFILE="${TMPDIR:-/tmp}/focus-timer.pid"

# `shortcuts run` only takes input as a file, and the Shortcut URL-encodes that
# file's *name* (not its contents), so the file is named after the goal.
goal_dir=$(mktemp -d -t focus-goal)
trap 'rm -rf "$goal_dir"' EXIT
goal_file="$goal_dir/${1//\//-}"
: > "$goal_file"

shortcuts run "Start Focus with Reduce Interruptions" --input-path "$goal_file" >/dev/null || exit 1

# Raycast ends its own session (and unblocks apps) after DURATION, but nothing
# turns the macOS Focus off. Do it here. Compare wall-clock time instead of one
# long `sleep`, so a sleeping laptop still ends on time after waking.
[ -f "$PIDFILE" ] && kill "$(cat "$PIDFILE")" 2>/dev/null
end=$(($(date +%s) + DURATION))
nohup bash -c "
  while [ \$(date +%s) -lt $end ]; do sleep 15; done
  shortcuts run 'Stop Focus'
  rm -f '$PIDFILE'
" >/dev/null 2>&1 &
echo $! > "$PIDFILE"
disown
