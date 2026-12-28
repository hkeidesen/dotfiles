local wezterm = require("wezterm")

local config = wezterm.config_builder()

-- Font config
config.font_dirs = { wezterm.home_dir .. "/Library/Fonts" }
config.font = wezterm.font("Hack Nerd Font Mono")
config.font = wezterm.font_with_fallback({
  "Hack Nerd Font Mono",
  "Symbols Nerd Font",
  { family = "Statusline Bar", scale = 1.1 },
  "Apple Color Emoji",
})
-- Kanagawa dragon, from kanagawa.nvim's extras/wezterm/kanagawa-dragon.lua.
config.force_reverse_video_cursor = true
config.colors = {
  foreground = "#c5c9c5",
  background = "#181616",
  cursor_bg = "#C8C093",
  cursor_fg = "#C8C093",
  cursor_border = "#C8C093",
  selection_fg = "#C8C093",
  selection_bg = "#2D4F67",
  scrollbar_thumb = "#16161D",
  split = "#16161D",
  ansi = {
    "#0D0C0C", "#C4746E", "#8A9A7B", "#C4B28A",
    "#8BA4B0", "#A292A3", "#8EA4A2", "#C8C093",
  },
  brights = {
    "#A6A69C", "#E46876", "#87A987", "#E6C384",
    "#7FB4CA", "#938AA9", "#7AA89F", "#C5C9C5",
  },
}
config.font_size = 14.0
config.line_height = 1.5
config.cell_width = 1.0
config.window_background_opacity = 1.0
config.macos_window_background_blur = 0

config.window_decorations = "RESIZE"
config.enable_tab_bar = false
config.window_padding = {
  left = 0,
  right = 0,
  top = 0,
  bottom = 0,
}
config.native_macos_fullscreen_mode = true

config.adjust_window_size_when_changing_font_size = false
config.hide_mouse_cursor_when_typing = true
config.scrollback_lines = 10000

config.send_composed_key_when_left_alt_is_pressed = true -- typing: { } [ ] | etc.
config.send_composed_key_when_right_alt_is_pressed = false -- sends Meta for tmux (M-a, M-b…)

-- Password-input detection flips on macOS Secure Keyboard Entry, which blocks skhd
-- system-wide and gets stuck on if a pane is left in an echo-off state (dead sudo/ssh prompt).
config.detect_password_input = false

-- Ctrl+V (claude's image paste) in a mosh pane with an image on the clipboard:
-- upload it to that host and paste its remote path, so claude there can attach
-- it (it can't see the Mac clipboard or local paths). Otherwise Ctrl+V passes
-- through untouched (vim, readline, local claude).
local clip_image_to_remote = wezterm.home_dir .. "/dotfiles/scripts/clip-image-to-remote"

local function mosh_host(pane)
  local info = pane:get_foreground_process_info()
  if not info or info.name ~= "mosh-client" or not info.argv[2] then
    return nil
  end
  -- argv[2] is the original mosh command line: "-# [opts] HOST [-- CMD] |"
  local cmdline = info.argv[2]:gsub(" |$", ""):gsub(" %-%- .*$", "")
  return cmdline:match("(%S+)$")
end

-- Coloured window border while the active pane is on a server (mosh), in that
-- host's tmux accent colour (tmux.conf.local), so a remote shell is obvious.
local host_border = { homelab = "#c4b28a", datadragon2 = "#c4746e" }

local host_labels = {
  [wezterm.hostname():match("^[^.]+")] = "MacBook",
  macdragon = "hl",
  datadragon2 = "dd2",
}
local window_labels = { claude = "Claude", codex = "Codex" }

wezterm.on("format-window-title", function(_, pane)
  -- Use the hostname and window name from tmux's terminal title.
  local title = pane.title:gsub("^%[mosh%]%s+", "")
  local host, name = title:match("^(%S+) ❐ .- ● %d+ (.+)$")
  local label = host_labels[host]
  if label then
    return label .. " · " .. (window_labels[name] or name)
  end
end)

wezterm.on("update-status", function(window, pane)
  local colour = host_border[mosh_host(pane) or ""]
  local overrides = window:get_config_overrides() or {}
  local current = overrides.window_frame and overrides.window_frame.border_left_color
  if current == colour then
    return
  end
  if colour then
    local w = "4pt"
    overrides.window_frame = {
      border_left_width = w, border_right_width = w,
      border_top_height = w, border_bottom_height = w,
      border_left_color = colour, border_right_color = colour,
      border_top_color = colour, border_bottom_color = colour,
    }
  else
    overrides.window_frame = nil
  end
  window:set_config_overrides(overrides)
end)

local function ctrl_v(window, pane)
  local host = mosh_host(pane)
  if host then
    local ok, path = wezterm.run_child_process({ clip_image_to_remote, host })
    if ok and path ~= "" then
      pane:send_paste(path)
      return
    end
  end
  window:perform_action(wezterm.action.SendKey({ key = "v", mods = "CTRL" }), pane)
end

-- Cmd+V with only an image on the clipboard (e.g. from the Paste app) pastes no
-- text, so the terminal sends nothing. Treat it as Ctrl+V so claude attaches it.
local function clipboard_is_image_only()
  local ok, text = wezterm.run_child_process({ "/usr/bin/pbpaste" })
  if ok and text ~= "" then
    return false
  end
  local ok2, info = wezterm.run_child_process({ "/usr/bin/osascript", "-e", "clipboard info" })
  return ok2 and (info:find("PNGf") or info:find("TIFF")) ~= nil
end

config.keys = {
  { key = "v", mods = "CTRL", action = wezterm.action_callback(ctrl_v) },
  {
    key = "v",
    mods = "CMD",
    action = wezterm.action_callback(function(window, pane)
      if clipboard_is_image_only() then
        ctrl_v(window, pane)
      else
        window:perform_action(wezterm.action.PasteFrom("Clipboard"), pane)
      end
    end),
  },
}

return config
