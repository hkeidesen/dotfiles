local buf = vim.api.nvim_get_current_buf()

local function format(name)
  require("conform").format({ bufnr = buf, formatters = { name }, async = true, lsp_format = "never" })
end

vim.api.nvim_buf_create_user_command(buf, "GoLines", function(opts)
  format(opts.bang and "golines_comments" or "golines")
end, { bang = true, desc = "Wrap long Go lines (! includes comments)" })

vim.api.nvim_buf_create_user_command(buf, "GoImports", function()
  format("goimports")
end, { desc = "Organize Go imports" })

-- Manual only: save follows the project's own formatter, so a gofumpt pass
-- never sneaks into teammates' files.
vim.api.nvim_buf_create_user_command(buf, "GoFumpt", function()
  format("gofumpt")
end, { desc = "Format with gofumpt" })

local function lint(opts)
  local file = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].modified or vim.fn.filereadable(file) == 0 then
    return vim.notify("Save the Go buffer before linting", vim.log.levels.WARN)
  end

  local dir = vim.fs.dirname(file)
  local cmd = {
    "golangci-lint", "run", "--issues-exit-code=1", "--path-mode=abs",
    "--output.json.path=stdout", "--output.text.path=", "--show-stats=false",
  }
  local config = require("custom.golangci").find_config(dir)
  if config then table.insert(cmd, "--config=" .. config) end
  table.insert(cmd, ".")

  local title = "GoLint " .. (opts.bang and dir or file)
  local win = vim.api.nvim_get_current_win()
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  vim.fn.setqflist({}, " ", { title = title, items = {} })
  local id = vim.fn.getqflist({ id = 0 }).id
  local ok, err = pcall(vim.system, cmd, { cwd = dir, text = true }, vim.schedule_wrap(function(result)
    local parsed, report = pcall(vim.json.decode, result.stdout or "")
    if result.code > 1 or not parsed or type(report) ~= "table" or not report.Issues then
      local message = vim.trim(result.stderr or "")
      return vim.notify(title .. " failed: " .. (message ~= "" and message or "invalid output"), vim.log.levels.ERROR)
    end
    if not vim.api.nvim_buf_is_valid(buf) or vim.api.nvim_buf_get_changedtick(buf) ~= tick then
      return vim.notify(title .. " discarded because the buffer changed", vim.log.levels.WARN)
    end

    local items = {}
    local target = vim.uv.fs_realpath(file) or file
    for _, issue in ipairs(report.Issues) do
      local pos = issue.Pos
      if opts.bang or (vim.uv.fs_realpath(pos.Filename) or pos.Filename) == target then
        table.insert(items, {
          filename = pos.Filename,
          lnum = pos.Line,
          col = pos.Column,
          text = issue.Text .. " (" .. issue.FromLinter .. ")",
        })
      end
    end
    vim.fn.setqflist({}, "r", { id = id, title = title, items = items })
    vim.notify(("%s: %d issues"):format(title, #items))
    if #items > 0 and vim.fn.getqflist({ id = 0 }).id == id
      and vim.api.nvim_get_current_win() == win and vim.api.nvim_get_current_buf() == buf then
      vim.cmd("botright copen")
      vim.api.nvim_set_current_win(win)
    end
  end))
  if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
end

vim.api.nvim_buf_create_user_command(buf, "GoLint", lint, { bang = true, desc = "Lint saved Go file (! shows package)" })

vim.api.nvim_buf_create_user_command(buf, "Go", function(opts)
  local file = vim.api.nvim_buf_get_name(buf)
  local dir = vim.fs.dirname(file)
  if not dir or vim.fn.isdirectory(dir) == 0 then
    return vim.notify("Open a Go file in an existing directory first", vim.log.levels.WARN)
  end
  local cmd = { "go" }
  for _, arg in ipairs(opts.fargs) do
    table.insert(cmd, arg == "%" and file or arg)
  end
  require("snacks").terminal.open(cmd, {
    cwd = dir,
    interactive = false,
  })
end, { nargs = "+", desc = "Run a Go command from this file's directory" })

vim.b[buf].undo_ftplugin = (vim.b[buf].undo_ftplugin or "")
  .. " | delcommand -buffer GoLines | delcommand -buffer GoImports | delcommand -buffer GoFumpt | delcommand -buffer GoLint | delcommand -buffer Go"
