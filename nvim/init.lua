vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.have_nerd_font = true
vim.o.exrc = true

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"
vim.opt.paste = false

vim.opt.showmode = false
vim.g.python3_host_prog = vim.fn.getcwd() .. "/.venv/bin/python"

vim.schedule(function()
  vim.opt.clipboard = "unnamedplus"
end)

-- Headless Linux servers (homelab/datadragon2 over mosh + tmux) have no
-- xclip, so yanks go to the Mac clipboard via OSC 52. Paste reads nvim's own
-- register: WezTerm/mosh never answer OSC 52 paste queries, so `p` would hang.
-- To paste from the Mac clipboard, use Cmd+V.
if vim.fn.has("linux") == 1 and not vim.env.DISPLAY and not vim.env.WAYLAND_DISPLAY then
  local osc52 = require("vim.ui.clipboard.osc52")
  local function paste()
    return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
  end
  vim.g.clipboard = {
    name = "OSC 52 (copy only)",
    copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end

-- Enable break indent
vim.opt.breakindent = true

-- Save undo history
vim.opt.undofile = true

-- Case-insensitive searching UNLESS \C or one or more capital letters in the search term
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- Keep signcolumn on by default
vim.opt.signcolumn = "yes"

-- Decrease update time
vim.opt.updatetime = 250

-- Decrease mapped sequence wait time
-- Displays which-key popup sooner
vim.opt.timeoutlen = 300

-- Configure how new splits should be opened
vim.opt.splitright = true
vim.opt.splitbelow = true

-- Sets how neovim will display certain whitespace characters in the editor.
--  See `:help 'list'`
--  and `:help 'listchars'`
vim.opt.list = true
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

-- reselects the text of the last edit
vim.keymap.set(
  "n",
  "gV",
  "`[v`]",
  { noremap = true, silent = true, desc = "Visually select the last changed or inserted text" }
)
vim.keymap.set(
  "x",
  "g/",
  "<Esc>/\\%V",
  { noremap = true, silent = true, desc = "Allows searching in visual selection" }
)

-- Put the current relative file path into clipboard
vim.keymap.set(
  "n",
  "<leader>y",
  "<cmd>:let @+ = expand('%')<CR>",
  { noremap = true, silent = true, desc = "Copy current file path to clipboard" }
)

-- Open TODOs in Snacks picker
vim.keymap.set(
  "n",
  "<leader>td",
  function() Snacks.picker.todo_comments() end,
  { noremap = true, silent = true, desc = "Open TODOs in Snacks picker" }
)

-- Open TODOs in QuickFix list
vim.keymap.set(
  "n",
  "<leader>tq",
  "<cmd>TodoQuickFix<CR>",
  { noremap = true, silent = true, desc = "Open all TODS in the project in the quickfix list" }
)

vim.keymap.set("n", "<leader>tn", function()
  -- Toggle line numbers
  vim.wo.number = not vim.wo.number
  vim.wo.relativenumber = not vim.wo.relativenumber

  -- Toggle indentation guides (if `ibl` is loaded)
  local ok, ibl = pcall(require, "ibl")
  if ok then
    local current_enabled = ibl.config.indent.char ~= ""
    ibl.setup({ indent = { char = current_enabled and "" or "▏" } })
  end
end, { desc = "Toggle number/relativenumber and indent guides" })

vim.keymap.set("n", "<leader>tx", function()
  local line = vim.api.nvim_get_current_line()
  local new
  if line:match("%[ %]") then
    new = line:gsub("%[ %]", "[x]", 1)
  elseif line:match("%[[xX]%]") then
    new = line:gsub("%[[xX]%]", "[ ]", 1)
  end
  if new then
    vim.api.nvim_set_current_line(new)
  end
end, { desc = "Toggle markdown checkbox on current line" })

-- Center screen on C-d and C-u
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Scroll down half page and center cursor" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Scroll up half page and center cursor" })
vim.keymap.set("n", "<C-f>", "<C-d>zz", { desc = "Scroll down half page and center cursor" })
vim.keymap.set("n", "<C-b>", "<C-u>zz", { desc = "Scroll up half page and center cursor" })

--Close all buffers but keep current
vim.keymap.set(
  "n",
  "<leader>o",
  ":%bd|e#",
  { noremap = true, silent = true, desc = "Close all buffers but keep current" }
)

-- Buffer management
vim.keymap.set("n", "<leader>bb", "<cmd>b#<CR>", { desc = "Previous buffer" })

-- Preview substitutions live, as you type!
vim.opt.inccommand = "split"

-- Show which line your cursor is on
vim.opt.cursorline = true

vim.api.nvim_create_autocmd("InsertEnter", {
  callback = function()
    vim.opt.cursorline = false
  end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
  callback = function()
    vim.opt.cursorline = true
  end,
})

-- Minimal number of screen lines to keep above and below the cursor.
vim.opt.scrolloff = 999
vim.keymap.set("v", "<", "<gv", { noremap = true, silent = true })
vim.keymap.set("v", ">", ">gv", { noremap = true, silent = true })

--  See `:help hlsearch`
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- action on entire buffer
vim.keymap.set("n", "dae", "ggVGd", { noremap = true, silent = true, desc = "Delete entire file" })
vim.keymap.set("n", "yae", "ggVGy", { noremap = true, silent = true, desc = "Yank entire file" })
vim.keymap.set("n", "cae", 'ggVG"_c', { noremap = true, silent = true, desc = "Change entire file" })
vim.keymap.set("n", "vae", "ggVG", { noremap = true, silent = true, desc = "Select entire file" })

-- Diagnostic keymaps
vim.keymap.set("n", "<C-q>", vim.diagnostic.setloclist, { desc = "Open diagnostic location list" })

-- Opening new terminals
-- INFO: cursorline + floating-window redraws are the main source of input lag in
-- snacks terminal — the shell echo moves the cursor on every keystroke, which
-- forces a full line re-highlight on a transparent float. Kill it locally.
vim.api.nvim_create_autocmd("TermOpen", {
  group = vim.api.nvim_create_augroup("custom-term-open", { clear = true }),
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.scrolloff = 0
    vim.opt_local.signcolumn = "no"
    vim.opt_local.cursorline = false
    vim.opt_local.foldcolumn = "0"
    vim.opt_local.statuscolumn = ""
    vim.opt_local.spell = false
    vim.opt_local.list = false
  end,
})

local job_id = 0
local function create_small_terminal()
  vim.cmd.vnew()
  vim.cmd.term()
  vim.cmd.wincmd("J")
  vim.api.nvim_win_set_height(0, 10)
  job_id = vim.bo.channel
end

vim.keymap.set("n", "<space>st", function()
  create_small_terminal()
end, { desc = "Crete a new small terminal" })

vim.keymap.set("n", "<leader>test", function()
  if job_id == 0 then
    create_small_terminal()
  end
  vim.fn.chansend(job_id, { "echo 'run tests!'\r\n" })
end, { desc = "Find and run tests in current directory" })

vim.keymap.set("t", "<esc><esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

vim.keymap.set("n", "<C-w><", ":vertical resize -10<CR>", { silent = true })
vim.keymap.set("n", "<C-w>>", ":vertical resize +10<CR>", { silent = true })
vim.keymap.set("n", "<C-w>-", ":resize -5<CR>", { silent = true })
vim.keymap.set("n", "<C-w>+", ":resize +5<CR>", { silent = true })

vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight when yanking (copying) text",
  group = vim.api.nvim_create_augroup("kickstart-highlight-yank", { clear = true }),
  callback = function()
    (vim.hl.hl_op or vim.hl.on_yank)()
  end,
})

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    error("Error cloning lazy.nvim:\n" .. out)
  end
end ---@diagnostic disable-next-line: undefined-field
vim.opt.rtp:prepend(lazypath)

local function toggle_diffview(cmd)
  if next(require("diffview.lib").views) == nil then
    vim.cmd(cmd)
  else
    vim.cmd("DiffviewClose")
  end
end

require("lazy").setup({
  { import = "custom/plugins" },
  { import = "kickstart/plugins" },
  "tpope/vim-sleuth",
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    keys = {
      {
        "<leader>?",
        function()
          require("which-key").show({ global = false })
        end,
        desc = "Find buffer-local keyboard shortcuts (which-key)",
      },
    },
    opts = {
      icons = {
        -- set icon mappings to true if you have a Nerd Font
        mappings = vim.g.have_nerd_font,
        -- If you are using a Nerd Font: set icons.keys to an empty table which will use the
        -- default whick-key.nvim defined Nerd Font icons, otherwise define a string table
        keys = vim.g.have_nerd_font and {} or {
          Up = "<Up> ",
          Down = "<Down> ",
          Left = "<Left> ",
          Right = "<Right> ",
          C = "<C-…> ",
          M = "<M-…> ",
          D = "<D-…> ",
          S = "<S-…> ",
          CR = "<CR> ",
          Esc = "<Esc> ",
          ScrollWheelDown = "<ScrollWheelDown> ",
          ScrollWheelUp = "<ScrollWheelUp> ",
          NL = "<NL> ",
          BS = "<BS> ",
          Space = "<Space> ",
          Tab = "<Tab> ",
          F1 = "<F1>",
          F2 = "<F2>",
          F3 = "<F3>",
          F4 = "<F4>",
          F5 = "<F5>",
          F6 = "<F6>",
          F7 = "<F7>",
          F8 = "<F8>",
          F9 = "<F9>",
          F10 = "<F10>",
          F11 = "<F11>",
          F12 = "<F12>",
        },
      },

      -- Document existing key chains
      spec = {
        { "<leader>c", group = "Code", mode = { "n", "x" } },
        { "<leader>d", group = "Debug" },
        { "<leader>r", group = "Rename" },
        { "<leader>s", group = "Search text" },
        { "<leader>t", group = "Toggles & terminal" },
        { "<leader>h", group = "Git hunks", mode = { "n", "x" } },
        { "<leader>f", group = "Find files & pickers" },
        { "<leader>a", group = "AI / Sidekick", mode = { "n", "x" } },
        { "<leader>x", group = "Diagnostics / Trouble" },
        { "<leader>q", group = "Quickfix" },
        { "<leader>b", group = "Buffers" },
        { "<leader>m", group = "Harpoon bookmarks" },
        { "<leader>u", group = "UI" },
      },
    },
  },
  {
    "kevinhwang91/nvim-ufo",
    dependencies = { "kevinhwang91/promise-async" },
    init = function()
      vim.o.foldcolumn = "1"
      vim.o.foldlevel = 99
      vim.o.foldlevelstart = 99
      vim.o.foldenable = true
    end,
    opts = {
      provider_selector = function(_, _, buftype)
        if buftype == "terminal" then
          return ""
        end
        return { "treesitter", "indent" }
      end,
      preview = {
        win_config = {
          border = { "", "", "", "", "", "", "", "" }, -- No border
          winblend = 0, -- Use the theme background
          maxheight = 20, -- Maximum height of the preview window
          maxwidth = 80, -- Maximum width of the preview window
        },
        mappings = {
          scrollU = "<C-u>", -- Scroll up in the preview
          scrollD = "<C-d>", -- Scroll down in the preview
        },
      },
    },
  },
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = {
      library = {
        -- Load luvit types when the `vim.uv` word is found
        { path = "luvit-meta/library", words = { "vim%.uv" } },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter-context",
    config = function()
      require("treesitter-context").setup({
        max_lines = 2,
        -- INFO: treesitter-context hooks CursorMoved globally — skip terminal
        -- and markdown buffers to keep terminal-mode input snappy.
        disable = function(lang, bufnr)
          if vim.bo[bufnr].buftype == "terminal" then return true end
          return lang == "markdown"
        end,
      })
    end,
  },
  { "Bilal2453/luvit-meta", lazy = true },
  {
    "NvChad/nvim-colorizer.lua",
    ft = { "css", "scss", "html", "vue", "javascript", "typescript", "typescriptreact", "javascriptreact" },
    opts = {},
  },
  { "wakatime/vim-wakatime", lazy = false },

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    config = function()
      -- The new main branch is parser-only; highlighting and indent must be enabled manually.
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          if vim.bo[ev.buf].buftype == "terminal" then return end
          if pcall(vim.treesitter.start, ev.buf) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
      -- install core parsers on startup (no-ops for already-installed ones)
      require("nvim-treesitter").install({
        "bash", "c_sharp", "diff", "go", "html", "json", "lua", "luadoc",
        "markdown", "markdown_inline", "python", "query",
        "scss", "typescript", "vim", "vimdoc", "vue", "yaml",
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    dependencies = { "nvim-treesitter" },
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
      })
      local select = require("nvim-treesitter-textobjects.select")
      vim.keymap.set({ "x", "o" }, "af", function() select.select_textobject("@function.outer", "textobjects") end, { desc = "Select outer function" })
      vim.keymap.set({ "x", "o" }, "if", function() select.select_textobject("@function.inner", "textobjects") end, { desc = "Select inner function" })
      vim.keymap.set({ "x", "o" }, "ac", function() select.select_textobject("@class.outer", "textobjects") end, { desc = "Select outer class" })
      vim.keymap.set({ "x", "o" }, "ic", function() select.select_textobject("@class.inner", "textobjects") end, { desc = "Select inner class" })
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "json",
        callback = function(event)
          vim.keymap.set({ "x", "o" }, "ap", function() select.select_textobject("@property.outer", "textobjects") end, { buffer = event.buf, desc = "Select JSON property" })
          vim.keymap.set({ "x", "o" }, "eo", function() select.select_textobject("@property.outer", "textobjects") end, { buffer = event.buf, desc = "Select JSON property" })
        end,
      })
    end,
  },
}, {
  -- plugin/restart_on_config_change.lua restarts nvim instead
  change_detection = { enabled = false },
  ui = {
    icons = vim.g.have_nerd_font and {} or {
      cmd = "⌘",
      config = "🛠",
      event = "📅",
      ft = "📂",
      init = "⚙",
      keys = "🗝",
      plugin = "🔌",
      runtime = "💻",
      require = "🌙",
      source = "📄",
      start = "🚀",
      task = "📌",
      lazy = "💤 ",
    },
  },
})


local minimal_diagnostics = {
  virtual_text = {
    current_line = true,
    source = true,
  },
  virtual_lines = false,
  underline = true,
  update_in_insert = false,
}

local detailed_diagnostics = {
  virtual_text = false,
  virtual_lines = {
    current_line = true,
  },
  underline = {
    severity = {
      min = vim.diagnostic.severity.HINT,
    },
  },
  update_in_insert = false,
}

vim.diagnostic.config(detailed_diagnostics)

local is_minimal = false
vim.keymap.set("n", "gK", function()
  is_minimal = not is_minimal
  vim.diagnostic.config(is_minimal and minimal_diagnostics or detailed_diagnostics)
  print(is_minimal and "Diagnostics: minimal view" or "Diagnostics: detailed view")
end, { desc = "Toggle diagnostic virtual_lines" })

require("ui.statusline")
require("ui.glanceClaudePlan")
vim.diagnostic.config({
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "󰅚",
      [vim.diagnostic.severity.WARN] = "󰀪",
      [vim.diagnostic.severity.INFO] = "󰋽",
      [vim.diagnostic.severity.HINT] = "󰌶",
    },
  },
})

-- Custom diagnostic line highlights that skip TODO/HACK/FIXME/NOTE lines
local diag_line_hl = require("custom.diagnostic_line_hl")
local line_hl_ns = diag_line_hl.ns
local refresh_line_hl = diag_line_hl.refresh

local line_hl_timers = {}
vim.api.nvim_create_autocmd("DiagnosticChanged", {
  group = vim.api.nvim_create_augroup("diagnostic_line_hl", { clear = true }),
  callback = function(args)
    local bufnr = args.buf
    if line_hl_timers[bufnr] then
      line_hl_timers[bufnr]:stop()
    end
    local timer = vim.uv.new_timer()
    line_hl_timers[bufnr] = timer
    timer:start(50, 0, vim.schedule_wrap(function()
      timer:stop()
      timer:close()
      line_hl_timers[bufnr] = nil
      if vim.api.nvim_buf_is_valid(bufnr) and vim.api.nvim_get_mode().mode:sub(1, 1) ~= "i" then
        refresh_line_hl(bufnr)
      end
    end))
  end,
})

-- Hide diagnostics in insert mode, restore on leave (save/restore view to prevent scroll jump)
local diag_insert_group = vim.api.nvim_create_augroup("diag_insert_toggle", { clear = true })
vim.api.nvim_create_autocmd("InsertEnter", {
  group = diag_insert_group,
  callback = function(args)
    local view = vim.fn.winsaveview()
    vim.diagnostic.config({ virtual_text = false, virtual_lines = false })
    vim.api.nvim_buf_clear_namespace(args.buf, line_hl_ns, 0, -1)
    vim.fn.winrestview(view)
  end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
  group = diag_insert_group,
  callback = function(args)
    local view = vim.fn.winsaveview()
    vim.diagnostic.config(is_minimal and minimal_diagnostics or detailed_diagnostics)
    refresh_line_hl(args.buf)
    vim.fn.winrestview(view)
  end,
})

local function setup_diagnostic_line_highlights()
  vim.api.nvim_set_hl(0, "DiagnosticLineError", { link = "DiagnosticVirtualTextError", default = true })
  vim.api.nvim_set_hl(0, "DiagnosticLineWarn", { link = "DiagnosticVirtualTextWarn", default = true })
end
setup_diagnostic_line_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("diagnostic_line_colors", { clear = true }),
  callback = setup_diagnostic_line_highlights,
})
