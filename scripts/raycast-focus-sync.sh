#!/bin/bash
# Keep macOS "Reduce Interruptions" in step with Raycast Focus sessions, however
# a session starts (root widget, Quicklink, deeplink) or ends (timer, cancel,
# complete). Raycast has no hook for this, but it logs every session start and
# end. launchd runs this every few seconds (com.user.raycast-focus-sync); each
# run reads only what Raycast logged since the last run.
# Needs the "Focus On" and "Stop Focus" Shortcuts.

LOGDIR="$HOME/Library/Logs/com.raycast.macos"
STATE="$HOME/Library/Caches/raycast-focus-sync.state"

log=$(ls -t "$LOGDIR"/raycast-x-*.log 2>/dev/null | head -1)
[ -n "$log" ] || exit 0
size=$(stat -f %z "$log")

last_log="" offset=""
[ -f "$STATE" ] && { IFS= read -r last_log; read -r offset; } < "$STATE"

if [ "$log" != "$last_log" ]; then
    # First run: skip old history. Raycast restarted with a new log: read all of it.
    [ -z "$last_log" ] && offset=$size || offset=0
fi
[ "$size" -lt "$offset" ] && offset=0
printf '%s\n%s\n' "$log" "$size" > "$STATE"
[ "$size" -eq "$offset" ] && exit 0

# Only the latest event counts (a start and end in the same window = ended).
event=$(tail -c +$((offset + 1)) "$log" | head -c $((size - offset)) |
    grep -o -E "macos-app (Starting|Tearing down) Focus session" | tail -1)

case "$event" in
    *Starting*) shortcuts run "Focus On" ;;
    *"Tearing down"*) shortcuts run "Stop Focus" ;;
esac
