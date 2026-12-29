#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Stop Focus
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🛑
# @raycast.packageName Focus

# Documentation:
# @raycast.description End the Raycast Focus session (unblocks apps) and turn off Reduce Interruptions

PIDFILE="${TMPDIR:-/tmp}/focus-timer.pid"

# Cancel the pending auto-stop from focus-start.sh so it can't cut a later session short.
[ -f "$PIDFILE" ] && kill "$(cat "$PIDFILE")" 2>/dev/null
rm -f "$PIDFILE"

# Ending the Raycast session is what unblocks the apps.
open -g "raycast://focus/complete"
shortcuts run "Stop Focus"
