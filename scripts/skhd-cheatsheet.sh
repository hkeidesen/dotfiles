#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Yabai Shortcuts (Skhd Cheatsheet)
# @raycast.mode fullOutput

# Optional parameters:
# @raycast.icon ⌨️
# @raycast.packageName skhd

# Documentation:
# @raycast.description See the keyboard shortcuts for tiling, moving, and focusing windows

SKHDRC="$HOME/dotfiles/skhdrc"

awk '
  BEGIN { after_blank = 1 }
  /^[[:space:]]*$/ { after_blank = 1; next }
  /^#/ {
    if (after_blank) {
      section = $0
      sub(/^# ?/, "", section)
      printf "\n%s\n", section
      dashes = ""
      for (i = 0; i < length(section); i++) dashes = dashes "-"
      print dashes
    }
    after_blank = 0
    next
  }
  {
    after_blank = 0
    separator = index($0, " : ")
    if (separator == 0) next
    key = substr($0, 1, separator - 1)
    cmd = substr($0, separator + 3)
    gsub(/yabai -m /, "", cmd)
    gsub(/^[ \t]+|[ \t]+$/, "", key)
    sub(/0x2E$/, "M", key)
    sub(/0x2B$/, ",", key)
    sub(/0x2F$/, ".", key)
    gsub(/alt/, "Option", key)
    gsub(/shift/, "Shift", key)
    gsub(/ctrl/, "Control", key)
    printf "  %-26s %s\n", key, cmd
  }
' "$SKHDRC"
