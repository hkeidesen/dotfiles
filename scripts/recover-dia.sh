#!/bin/sh

# @raycast.schemaVersion 1
# @raycast.title Recover Dia in Yabai
# @raycast.mode compact
# @raycast.icon 🪟
# @raycast.packageName Yabai
# @raycast.description Recover a Dia window that Yabai cannot tile on the current desktop

set -eu
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"

space=$(yabai -m query --spaces --space | jq -er '.index // empty')
windows=$(yabai -m query --windows --space "$space")
visible_dia='any(.[]; .app == "Dia" and .["has-ax-reference"] and .["is-visible"])'

if printf '%s\n' "$windows" | jq -e "$visible_dia" >/dev/null; then
  echo "Yabai already sees a usable Dia window on desktop $space."
  exit 0
fi

if ! printf '%s\n' "$windows" | jq -e 'any(.[]; .app == "Dia" and (.["has-ax-reference"] | not))' >/dev/null; then
  echo "Bring Dia to desktop $space and open a window there, then try again." >&2
  exit 1
fi

yabai --restart-service
for delay in 1 1 1 1 1; do
  sleep "$delay"
  if windows=$(yabai -m query --windows --space "$space" 2>/dev/null) &&
     printf '%s\n' "$windows" | jq -e "$visible_dia" >/dev/null; then
    echo "Yabai can see Dia again on desktop $space."
    exit 0
  fi
done

echo "Yabai restarted but still cannot see a usable Dia window. Try opening a new window in Dia." >&2
exit 1
