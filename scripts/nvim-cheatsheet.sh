#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Neovim Cheatsheet
# @raycast.mode fullOutput

# Optional parameters:
# @raycast.icon 📝
# @raycast.packageName nvim

# Documentation:
# @raycast.description See Neovim keybind flows (search and replace, ...)

cat <<'EOF'

Search & replace: current buffer
--------------------------------
  :%s/old/new/g                 Replace all in file (live preview split)
  :%s/old/new/gc                Same, confirm each (y/n/a/q)
  *  then  :%s//new/g           Search word under cursor, empty pattern reuses it
  V (select)  :s/old/new/g      Replace only within selected lines
  \<word\>                      Whole-word match inside a pattern

Search & replace: project (grep -> quickfix)
--------------------------------------------
  Space s g                     Grep project root (Space s G = cwd)
  Space s w                     Grep word/selection (Space s W = cwd)
  Ctrl-q                        Send results to quickfix (opens Trouble)
  :cdo s/old/new/gc | update    Replace on each quickfix line, confirm, save
  :cfdo %s/old/new/g | update   Replace in every quickfix file, save
  ]q  /  [q                     Next / previous quickfix entry
  Space x Q                     Toggle quickfix in Trouble
  Space s r                     Resume last search
  (quickfix re-greps itself on save, so stale lines show as warnings)

Search & replace: project (grug-far)
------------------------------------
  :GrugFar                      Open search/replace panel
  Space r                       Replace all
  Space s                       Sync edits made in the result list back to files
  Space q                       Send results to quickfix
  Enter                         Go to location
  Space c                       Close
  g?                            Help

Text objects (y/d/c/v + object)
-------------------------------
  yif                           Yank function body (cursor anywhere in func)
  yaf                           Yank whole function incl. signature
  yi{                           Yank inside nearest { } (can be a nested block)
  yic  /  yac                   Yank inside / around type (struct, class)
  vif  then  y                  Preview selection first, then yank
  dif  /  cif                   Delete / change function body
EOF
