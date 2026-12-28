-- Zoom the current window into its own tab instead of Snacks.zen's floating
-- copy: a real window on the same buffer, so LSP/diagnostics/signcolumn work
-- exactly as normal, there's no cursor-sync-to-parent needed, and every other
-- window (including the Claude terminal split) is untouched -- no more
-- reaching into claudecode.nvim's terminal state at all.
local function toggle_zoom()
  if vim.t.zoomed then
    vim.cmd("tabclose")
  else
    vim.cmd("tab split")
    vim.t.zoomed = true
  end
end

local function find_files(root)
  local cwd = vim.fn.getcwd()
  if root then
    cwd = vim.fs.root(0, ".git") or vim.fs.root(cwd, ".git") or cwd
  end
  Snacks.picker.files({
    cwd = cwd,
    hidden = true,
    filter = {
      transform = function(picker, filter)
        local dir = cwd
        local pattern = filter.pattern
        if pattern:sub(1, 1) == "/" or pattern:sub(1, 2) == "~/" then
          local path, pos = pattern:match("^(.-)(:%d+[:%d]*)$")
          path = vim.fs.normalize(path or pattern)
          pos = pos or ""
          if path:sub(1, #cwd + 1) == cwd .. "/" then
            filter.pattern = path:sub(#cwd + 2) .. pos
          elseif vim.fn.filereadable(path) == 1 then
            dir = vim.fs.dirname(path)
            filter.pattern = vim.fs.basename(path) .. pos
          end
        end
        if picker:cwd() ~= dir then
          picker:set_cwd(dir)
          filter.cwd = dir
          return true
        end
      end,
    },
  })
end

local grep_excludes = {
  "**/.git/**", "**/.cache/**", "**/.venv/**", "**/.direnv/**",
  "**/.idea/**", "**/.vscode/**", "**/node_modules/**", "**/dist/**",
  "**/build/**", "**/coverage/**", "**/vendor/**", "**/.next/**", "**/.nuxt/**",
}

return {
  "folke/snacks.nvim",
  priority = 1000,
  dependencies = {
    { "ThePrimeagen/harpoon", branch = "harpoon2", dependencies = { "nvim-lua/plenary.nvim" }, opts = {} },
  },
  init = function()
    require("custom.picker_quickfix").setup()
  end,
  lazy = false,
  opts = {
    bigfile = { enabled = true },
    notifier = { enabled = true, timeout = 3000 },
    dashboard = { enabled = false },
    input = { enabled = true },
    terminal = { enabled = true, win = { style = "terminal", position = "float", bo = { bufhidden = "hide" } } },
    words = { enabled = true },
    scratch = { enabled = true },
    lazygit = { enabled = true },
    gitbrowse = { enabled = true },
    bufdelete = { enabled = true },
    picker = {
      enabled = true,
      ui_select = true,
      actions = { send_to_quickfix = function(picker) require("custom.picker_quickfix").send(picker) end },
      win = {
        input = { keys = { ["<c-q>"] = { "send_to_quickfix", mode = { "i", "n" } } } },
        list = { keys = { ["<c-q>"] = "send_to_quickfix" } },
      },
      sources = {
        grep = { hidden = true, follow = true, exclude = grep_excludes },
        grep_word = { hidden = true, follow = true, exclude = grep_excludes },
        -- Snacks defaults `lines` to an ivy layout previewing in the main
        -- window; use the same layout as every other picker instead.
        lines = {
          layout = {
            preset = function() return vim.o.columns >= 120 and "default" or "vertical" end,
            preview = true,
          },
        },
      },
    },
    explorer = { enabled = false },
    indent = { enabled = false },
    scroll = { enabled = false },
    statuscolumn = { enabled = false },
  },
  keys = {
    { "<leader>ff", function() find_files(true) end, desc = "Find files by name (project root)" },
    { "<leader>fF", function() find_files(false) end, desc = "Find files by name (current directory)" },
    { "<leader>fg", function() Snacks.picker.grep({ cwd = require("custom.pickers").root() }) end, desc = "Search text (grep, project root)" },
    { "<leader>fG", function() Snacks.picker.grep() end, desc = "Search text (grep, current directory)" },
    { "<leader>fr", function() Snacks.picker.recent() end, desc = "Find Recent" },
    { "<leader>fb", function() Snacks.picker.buffers() end, desc = "Find Buffers" },
    { "<leader><leader>", function() Snacks.picker.buffers() end, desc = "Find Buffers" },
    { "<leader>f/", function() Snacks.picker.lines() end, desc = "Search text in current buffer" },
    { "<leader>sg", function() Snacks.picker.grep({ cwd = require("custom.pickers").root() }) end, desc = "Search text (grep, project root)" },
    { "<leader>sG", function() Snacks.picker.grep() end, desc = "Search text (grep, current directory)" },
    { "<leader>sw", function() Snacks.picker.grep_word({ cwd = require("custom.pickers").root() }) end, mode = { "n", "x" }, desc = "Search Word or Selection (Project Root)" },
    { "<leader>sW", function() Snacks.picker.grep_word() end, mode = { "n", "x" }, desc = "Search Word or Selection (Current Directory)" },
    { "<leader>fw", function() Snacks.picker.grep_word({ cwd = require("custom.pickers").root() }) end, mode = { "n", "x" }, desc = "Search Word or Selection" },
    { "<leader>sr", function() Snacks.picker.resume() end, desc = "Resume Search" },
    { "<leader>fh", function() Snacks.picker.help() end, desc = "Find Help" },
    { "<leader>fk", function() Snacks.picker.keymaps() end, desc = "Find keyboard shortcuts / keymaps" },
    { "<leader>fd", function() Snacks.picker.diagnostics_buffer() end, desc = "Find diagnostics (current buffer)" },
    { "<leader>fs", function() Snacks.picker.lsp_symbols() end, desc = "Find symbols (current buffer)" },
    { "<leader>fS", function() Snacks.picker.lsp_workspace_symbols() end, desc = "Find symbols (project)" },
    { "<leader>ca", vim.lsp.buf.code_action, mode = { "n", "x" }, desc = "Code Actions" },
    { "<leader>gs", function() require("custom.pickers").git_status() end, desc = "Git Status" },
    { "<leader>gc", function() Snacks.picker.git_log() end, desc = "Git Commits" },
    { "<leader>gb", function() Snacks.picker.git_branches() end, desc = "Git Branches" },
    { "<leader>gh", function() Snacks.picker.git_log_file() end, desc = "Git File History" },
    { "<leader>:", function() Snacks.picker.command_history() end, desc = "Command History" },
    { "<leader>fp", function() require("custom.pickers").plans() end, desc = "Find Plans" },
    { "<leader>ft", function() Snacks.picker.todo_comments() end, desc = "Find TODOs" },
    { "<leader>qo", "<cmd>copen<CR>", desc = "Open Quickfix" },
    { "<leader>qc", "<cmd>cclose<CR>", desc = "Close Quickfix" },
    { "]q", "<cmd>cnext<CR>", desc = "Next Quickfix" },
    { "[q", "<cmd>cprev<CR>", desc = "Previous Quickfix" },
    { "<leader>ma", function() require("harpoon"):list():add() end, desc = "Harpoon Add" },
    { "<leader>md", function() require("harpoon"):list():remove() end, desc = "Harpoon Remove" },
    { "<leader>mc", function()
      require("harpoon"):list():clear()
      vim.notify("Harpoon cleared", vim.log.levels.INFO)
    end, desc = "Harpoon Clear All" },
    { "<C-e>", function() require("custom.pickers").harpoon() end, desc = "Harpoon Menu" },
    { "<leader>1", function() require("harpoon"):list():select(1) end, desc = "Harpoon 1" },
    { "<leader>2", function() require("harpoon"):list():select(2) end, desc = "Harpoon 2" },
    { "<leader>3", function() require("harpoon"):list():select(3) end, desc = "Harpoon 3" },
    { "<leader>4", function() require("harpoon"):list():select(4) end, desc = "Harpoon 4" },
    { "<leader>tt", function() Snacks.terminal.toggle() end, mode = { "n", "t" }, desc = "Toggle Terminal" },
    { "<leader>lg", function() Snacks.lazygit() end, desc = "Lazygit" },
    { "<leader>gB", function() Snacks.gitbrowse() end, desc = "Git Browse", mode = { "n", "v" } },
    { "<leader>z", toggle_zoom, desc = "Zoom Window" },
    { "<leader>.", function() Snacks.scratch() end, desc = "Scratch Buffer" },
    { "<leader>bd", function() Snacks.bufdelete() end, desc = "Delete Buffer" },
    { "]w", function() Snacks.words.jump(1, true) end, desc = "Next Word Reference" },
    { "[w", function() Snacks.words.jump(-1, true) end, desc = "Prev Word Reference" },
  },
}
