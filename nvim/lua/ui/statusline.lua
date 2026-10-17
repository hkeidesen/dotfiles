-- lua/ui/statusline.lua
local M = {}

local api, fn, bo = vim.api, vim.fn, vim.bo
local get_opt = api.nvim_get_option_value

-- bring in the tiny tools module you made earlier
local tools = require("custom.tools")

-- icons
local ok_mini, mini_icons = pcall(require, "mini.icons")
if ok_mini then
  pcall(mini_icons.setup)
end

local icons = tools.ui.icons

-- ───────────────────────────────────────────────────────────
-- HL + ICON setup
-- ───────────────────────────────────────────────────────────

-- Derive custom highlights from the active colorscheme.
local function setup_highlights()
  local function hl(name)
    return api.nvim_get_hl(0, { name = name, link = false })
  end
  local normal = hl("Normal")
  local statusline = hl("StatusLine")
  local modes = {
    Normal = "Function",
    Insert = "String",
    Visual = "Statement",
    Replace = "DiagnosticError",
    Command = "DiagnosticWarn",
    Terminal = "DiagnosticInfo",
  }
  for mode, source in pairs(modes) do
    api.nvim_set_hl(0, "StatuslineMode" .. mode, {
      fg = normal.bg or statusline.bg,
      bg = hl(source).fg or normal.fg,
      bold = true,
    })
  end
  api.nvim_set_hl(0, "StatuslineScrollbar", {
    fg = hl("Function").fg or normal.fg,
    bg = hl("CursorLine").bg or statusline.bg or normal.bg,
  })
end
setup_highlights()

-- Add a command to reload the entire Neovim configuration
vim.api.nvim_create_user_command("Reload", function()
  -- Clear all Lua modules from cache (more comprehensive approach)
  for name, _ in pairs(package.loaded) do
    if name:match("^custom") or name:match("^ui") or name:match("^kickstart") then
      package.loaded[name] = nil
    end
  end
  
  -- Clear any autocommands we might have created to avoid duplicates
  pcall(vim.api.nvim_del_augroup_by_name, "StatuslineGit")
  
  -- Re-source the init.lua file
  dofile(vim.fn.stdpath("config") .. "/init.lua")
  
  -- Force a full redraw
  vim.cmd("redraw!")
  
  print("Configuration reloaded!")
end, { desc = "Reload Neovim configuration" })

-- Mode map: short label + highlight group
local MODE_MAP = {
  ["n"]     = { "NORMAL",  "StatuslineModeNormal" },
  ["no"]    = { "O-PEND",  "StatuslineModeNormal" },
  ["nov"]   = { "O-PEND",  "StatuslineModeNormal" },
  ["noV"]   = { "O-PEND",  "StatuslineModeNormal" },
  ["no\22"] = { "O-PEND",  "StatuslineModeNormal" },
  ["niI"]   = { "NORMAL",  "StatuslineModeNormal" },
  ["niR"]   = { "NORMAL",  "StatuslineModeNormal" },
  ["niV"]   = { "NORMAL",  "StatuslineModeNormal" },
  ["nt"]    = { "NORMAL",  "StatuslineModeNormal" },
  ["v"]     = { "VISUAL",  "StatuslineModeVisual" },
  ["vs"]    = { "VISUAL",  "StatuslineModeVisual" },
  ["V"]     = { "V-LINE",  "StatuslineModeVisual" },
  ["Vs"]    = { "V-LINE",  "StatuslineModeVisual" },
  ["\22"]   = { "V-BLCK",  "StatuslineModeVisual" },
  ["\22s"]  = { "V-BLCK",  "StatuslineModeVisual" },
  ["s"]     = { "SELECT",  "StatuslineModeVisual" },
  ["S"]     = { "S-LINE",  "StatuslineModeVisual" },
  ["\19"]   = { "S-BLCK",  "StatuslineModeVisual" },
  ["i"]     = { "INSERT",  "StatuslineModeInsert" },
  ["ic"]    = { "INSERT",  "StatuslineModeInsert" },
  ["ix"]    = { "INSERT",  "StatuslineModeInsert" },
  ["R"]     = { "RPLACE",  "StatuslineModeReplace" },
  ["Rc"]    = { "RPLACE",  "StatuslineModeReplace" },
  ["Rx"]    = { "RPLACE",  "StatuslineModeReplace" },
  ["Rv"]    = { "V-RPLC",  "StatuslineModeReplace" },
  ["Rvc"]   = { "V-RPLC",  "StatuslineModeReplace" },
  ["Rvx"]   = { "V-RPLC",  "StatuslineModeReplace" },
  ["c"]     = { "COMAND",  "StatuslineModeCommand" },
  ["cv"]    = { "EX",      "StatuslineModeCommand" },
  ["ce"]    = { "EX",      "StatuslineModeCommand" },
  ["r"]     = { "PROMPT",  "StatuslineModeCommand" },
  ["rm"]    = { "MORE",    "StatuslineModeCommand" },
  ["r?"]    = { "CONFRM",  "StatuslineModeCommand" },
  ["!"]     = { "SHELL",   "StatuslineModeCommand" },
  ["t"]     = { "TERMNL",  "StatuslineModeTerminal" },
}

local HL = {
  branch = { "Function", icons.branch },
  file = { "NonText", icons.node },
  fileinfo = { "Function", icons.document },
  nomodifiable = { "DiagnosticWarn", icons.bullet },
  modified = { "DiagnosticError", icons.bullet },
  readonly = { "DiagnosticWarn", icons.lock },
  error = { "DiagnosticError", icons.error },
  warn = { "DiagnosticWarn", icons.warning },
  visual = { "DiagnosticInfo", "‹› " },
}

local ICON = {}
for k, v in pairs(HL) do
  ICON[k] = tools.hl_str(v[1], v[2])
end

local ORDER = {
  "pad",
  "mode",
  "path",
  "venv",
  "gotest",
  "mod",
  "ro",
  "sep",
  "git",
  "diag",
  "fileinfo",
  "pad",
  "scrollbar",
  "pad",
}

local PAD, SEP = " ", "%="
-- Statusline Bar provides one rectangle translated through 32 positions.
local SBAR = {}
for i = 0, 31 do
  SBAR[i + 1] = fn.nr2char(0x100000 + i)
end

-- ───────────────────────────────────────────────────────────
-- diagnostic / LSP caches (avoid recomputing on every render)
-- ───────────────────────────────────────────────────────────
local diag_cache = {} -- [bufnr] = { err = N, warn = N }
local lsp_diag_available = {} -- [bufnr] = bool

local function refresh_diag_cache(bufnr)
  if not bufnr or bufnr == 0 then
    bufnr = api.nvim_get_current_buf()
  end
  local counts = { err = 0, warn = 0 }
  if type(vim.diagnostic.count) == "function" then
    local ok, t = pcall(vim.diagnostic.count, bufnr)
    if ok and type(t) == "table" then
      counts.err = t[vim.diagnostic.severity.ERROR] or 0
      counts.warn = t[vim.diagnostic.severity.WARN] or 0
    end
  else
    counts.err = #vim.diagnostic.get(bufnr, { severity = vim.diagnostic.severity.ERROR })
    counts.warn = #vim.diagnostic.get(bufnr, { severity = vim.diagnostic.severity.WARN })
  end
  diag_cache[bufnr] = counts
end

local function refresh_lsp_available(bufnr)
  if not bufnr or bufnr == 0 then
    bufnr = api.nvim_get_current_buf()
  end
  local method = vim.lsp.protocol.Methods.textDocument_publishDiagnostics
  for _, client in pairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if client:supports_method(method) then
      lsp_diag_available[bufnr] = true
      return
    end
  end
  lsp_diag_available[bufnr] = false
end

local cache_aug = api.nvim_create_augroup("StatuslineDiagCache", { clear = true })
api.nvim_create_autocmd("DiagnosticChanged", {
  group = cache_aug,
  callback = function(args)
    refresh_diag_cache(args.buf)
    vim.cmd("redrawstatus")
  end,
})
api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
  group = cache_aug,
  callback = function(args)
    refresh_lsp_available(args.buf)
    refresh_diag_cache(args.buf)
    vim.cmd("redrawstatus")
  end,
})
api.nvim_create_autocmd("BufDelete", {
  group = cache_aug,
  callback = function(args)
    diag_cache[args.buf] = nil
    lsp_diag_available[args.buf] = nil
  end,
})

-- ───────────────────────────────────────────────────────────
-- utils
-- ───────────────────────────────────────────────────────────
local function concat(parts)
  local out, i = {}, 1
  for _, k in ipairs(ORDER) do
    local v = parts[k]
    if v and v ~= "" then
      out[i] = v
      i = i + 1
    end
  end
  return table.concat(out, " ")
end

local function esc_str(str)
  return str:gsub("([%(%)%%%+%-%*%?%[%]%^%$])", "%%%1")
end

local function stl_width(s)
  s = (s or ""):gsub("%%#.-#", ""):gsub("%%%*", ""):gsub("%%%%", "%%"):gsub("%%[%w%p]", "")
  return api.nvim_strwidth(s)
end

-- ───────────────────────────────────────────────────────────
-- git remote cache (async)
-- ───────────────────────────────────────────────────────────
local git_remote_cache, git_remote_pending = {}, {}
local function git_remote_cached(root)
  if not root then
    return nil
  end
  if git_remote_cache[root] ~= nil then
    return git_remote_cache[root] ~= "" and git_remote_cache[root] or nil
  end
  git_remote_cache[root] = ""
  if git_remote_pending[root] then
    return nil
  end
  git_remote_pending[root] = true
  vim.system({ "git", "-C", root, "remote" }, { text = true }, function(res)
    local name
    if res.code == 0 and res.stdout and res.stdout ~= "" then
      name = res.stdout:match("([^\n]+)") or "origin"
    end
    git_remote_cache[root] = name or "origin"
    git_remote_pending[root] = nil
    vim.schedule(function()
      vim.cmd("redrawstatus")
    end)
  end)
  return nil
end

-- ───────────────────────────────────────────────────────────
-- widgets
-- ───────────────────────────────────────────────────────────
local function file_icon_and_hl(file_name)
  if ok_mini then
    local icon, hl = mini_icons.get("file", file_name)
    return icon, hl
  end
  return icons.node, "NonText"
end

local function path_widget(root, fname)
  local file_name = fn.fnamemodify(fname, ":t")
  if fname == "" then
    file_name = "[No Name]"
  end
  local icon, hl = file_icon_and_hl(file_name)
  local path = tools.hl_str(hl, icon) .. file_name

  if bo.buftype == "help" then
    return ICON.file .. path
  end

  local dir_path = fn.fnamemodify(fname, ":h") .. "/"
  if dir_path == "./" then
    dir_path = ""
  end

  -- branch from gitsigns (no per-render git exec)
  local gs = vim.b.gitsigns_status_dict
  local branch = (gs and gs.head) or vim.b.gitsigns_head

  -- cached remote (async)
  local remote = git_remote_cached(root)

  local repo_info = ""
  if branch then
    if root then
      dir_path = dir_path:gsub("^" .. esc_str(root) .. "/", "")
    end
    if remote then
      repo_info = string.format("%s %s @ %s ", ICON.branch, remote, branch)
    else
      repo_info = string.format("%s %s ", ICON.branch, branch)
    end
  end

  local win_w = api.nvim_win_get_width(0)
  local need = stl_width(repo_info) + stl_width(path) + api.nvim_strwidth(dir_path)
  if win_w < need + 5 then
    dir_path = ""
  end
  if win_w < need - #dir_path then
    repo_info = ""
  end

  return repo_info .. ICON.file .. " " .. dir_path .. path
end

-- The installed Gitsigns API only exposes unstaged hunks publicly.
-- Reuse its cached display hunks so rendering never launches Git processes.
local function git_widget()
  local cache = package.loaded["gitsigns.cache"]
  local entry = cache and cache.cache[api.nvim_get_current_buf()]
  if not entry or not entry.hunks then
    return ""
  end
  local unstaged = #entry.hunks
  local staged = entry.hunks_staged and #entry.hunks_staged
  local parts = {}
  if staged then
    parts[#parts + 1] = tools.hl_str(staged > 0 and "GitSignsAdd" or "StatusLine", "staged:" .. staged)
  end
  parts[#parts + 1] = tools.hl_str(unstaged > 0 and "GitSignsChange" or "StatusLine", "unstaged:" .. unstaged)
  return table.concat(parts, " ")
end

local function diagnostics_widget()
  local bufnr = api.nvim_get_current_buf()
  if not lsp_diag_available[bufnr] then
    return ""
  end

  local counts = diag_cache[bufnr] or { err = 0, warn = 0 }
  local err = string.format("%-3d", counts.err)
  local warn = string.format("%-3d", counts.warn)
  return string.format(
    "%s %s %s %s",
    tools.hl_str(counts.err > 0 and "DiagnosticError" or "StatusLine", icons.error),
    tools.hl_str(counts.err > 0 and "DiagnosticError" or "StatusLine", err),
    tools.hl_str(counts.warn > 0 and "DiagnosticWarn" or "StatusLine", icons.warning),
    tools.hl_str(counts.warn > 0 and "DiagnosticWarn" or "StatusLine", warn)
  )
end

local function fileinfo_widget()
  if bo.buftype == "terminal" then
    return ""
  end
  local ft = get_opt("filetype", {})
  local lines = tools.group_number(api.nvim_buf_line_count(0), ",")
  local str = ICON.fileinfo .. " "

  if not tools.nonprog_modes[ft] then
    return str .. string.format("%3s lines", lines)
  end

  local wc = fn.wordcount()
  if not wc.visual_words then
    return str .. string.format("%3s lines  %3s words", lines, tools.group_number(wc.words, ","))
  end

  local vlines = math.abs(fn.line(".") - fn.line("v")) + 1
  return str
    .. string.format(
      "%3s lines %3s words %3s chars",
      tools.group_number(vlines, ","),
      tools.group_number(wc.visual_words, ","),
      tools.group_number(wc.visual_chars, ",")
    )
end

local function venv_widget()
  if bo.filetype ~= "python" then
    return ""
  end
  local env = vim.env.VIRTUAL_ENV
  if env and env ~= "" then
    return tools.hl_str("Comment", string.format("[.venv: %s]", fn.fnamemodify(env, ":t")))
  end
  env = vim.env.CONDA_DEFAULT_ENV
  if env and env ~= "" then
    return tools.hl_str("Comment", string.format("[conda: %s]", env))
  end
  return tools.hl_str("Comment", "[no venv]")
end

local function go_test_widget()
  if bo.filetype ~= "go" then
    return ""
  end

  local status = vim.g.go_test_status
  if status and status ~= "" then
    return status
  end

  return ""
end

local function mode_widget()
  local mode = api.nvim_get_mode().mode
  local m = MODE_MAP[mode] or MODE_MAP[mode:sub(1, 1)] or { "NORMAL", "StatuslineModeNormal" }
  return string.format("%%#%s# %s %%*", m[2], m[1])
end

local function scrollbar_widget()
  if bo.buftype == "terminal" then
    return ""
  end
  local cur = api.nvim_win_get_cursor(0)[1]
  local total = api.nvim_buf_line_count(0)
  local idx = math.floor((cur - 1) / math.max(total - 1, 1) * (#SBAR - 1) + 0.5) + 1
  return tools.hl_str("StatuslineScrollbar", SBAR[idx]:rep(2))
end

-- ───────────────────────────────────────────────────────────
-- render
-- ───────────────────────────────────────────────────────────
function M.render()
  if bo.buftype == "terminal" then
    return " " .. mode_widget() .. "  %=" .. " "
  end

  local fname = api.nvim_buf_get_name(0)

  -- Hide statusline on empty unnamed buffers (landing page)
  if fname == "" and bo.buftype == "" and api.nvim_buf_line_count(0) <= 1 then
    return ""
  end
  local root = (bo.buftype == "" and tools.get_path_root(fname)) or nil
  if bo.buftype ~= "" and bo.buftype ~= "help" then
    fname = bo.ft
  end

  local buf = api.nvim_win_get_buf(vim.g.statusline_winid)

  local parts = {
    pad = PAD,
    mode = mode_widget(),
    path = path_widget(root, fname),
    venv = venv_widget(),
    gotest = go_test_widget(),
    mod = get_opt("modifiable", { buf = buf }) and (get_opt("modified", { buf = buf }) and ICON.modified or "")
      or ICON.nomodifiable,
    ro = get_opt("readonly", { buf = buf }) and ICON.readonly or "",
    sep = SEP,
    git = git_widget(),
    diag = diagnostics_widget(),
    fileinfo = fileinfo_widget(),
    scrollbar = scrollbar_widget(),
  }
  return concat(parts)
end

-- set it here (simple) — or do this from your plugin spec
vim.o.laststatus = 3
vim.o.statusline = "%!v:lua.require('ui.statusline').render()"

-- keep it fresh + cheap
local aug = api.nvim_create_augroup("StatuslineGit", { clear = true })
api.nvim_create_autocmd("User", {
  group = aug,
  pattern = "GitSignsUpdate",
  callback = function()
    vim.cmd("redrawstatus")
  end,
})
api.nvim_create_autocmd("ModeChanged", {
  group = aug,
  callback = function()
    if bo.buftype == "terminal" then return end
    vim.cmd("redrawstatus")
  end,
})
api.nvim_create_autocmd("DirChanged", {
  group = aug,
  callback = function()
    git_remote_cache = {}
  end,
})

-- Refresh custom highlights when colorscheme changes
api.nvim_create_autocmd("ColorScheme", {
  group = aug,
  callback = function()
    setup_highlights()
    vim.cmd("redrawstatus")
  end,
})

return M
