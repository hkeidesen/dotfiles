local M = {}

function M.root()
  local cwd = vim.fn.getcwd()
  return vim.fs.root(0, ".git") or vim.fs.root(cwd, ".git") or cwd
end

function M.plans()
  local files = vim.fn.glob(vim.fn.expand("~/.claude/plans/*.md"), false, true)
  if #files == 0 then
    vim.notify("No plans found in ~/.claude/plans/", vim.log.levels.WARN)
    return
  end
  local items = {}
  for _, path in ipairs(files) do
    local repo, branch, updated
    local title = vim.fn.fnamemodify(path, ":t:r")
    local in_frontmatter = false
    for _, line in ipairs(vim.fn.readfile(path, "", 10)) do
      if line:match("^---") then
        if in_frontmatter then break end
        in_frontmatter = true
      elseif in_frontmatter then
        repo = repo or line:match("^repo:%s*(.+)")
        branch = branch or line:match("^branch:%s*(.+)")
        updated = updated or line:match("^updated:%s*(.+)")
      else
        title = line:match("^#%s+(.+)") or title
      end
    end
    local stat = vim.uv.fs_stat(path)
    updated = updated or (stat and os.date("%Y-%m-%d", stat.mtime.sec) or "unknown")
    local label = "[" .. updated .. "]"
    if repo then label = label .. " " .. repo .. (branch and "@" .. branch or "") end
    label = label .. " — " .. title
    items[#items + 1] = { file = path, text = label, updated = updated }
  end
  table.sort(items, function(a, b) return a.updated > b.updated end)
  return Snacks.picker({ title = "Plans", items = items, format = "text", preview = "file" })
end

function M.harpoon()
  local harpoon = require("harpoon")
  local items = {}
  for index, item in ipairs(harpoon:list().items) do
    if item.value and item.value ~= "" then
      items[#items + 1] = { text = index .. ": " .. item.value, file = item.value, index = index }
    end
  end
  if #items == 0 then
    vim.notify("Harpoon empty", vim.log.levels.WARN)
    return
  end
  return Snacks.picker({
    title = "Harpoon", items = items, format = "text", preview = "file",
    confirm = function(picker, item)
      if not item then return end
      picker:norm(function()
        picker:close()
        harpoon:list():select(item.index)
      end)
    end,
  })
end

local function git_files(picker, command)
  for _, item in ipairs(picker:selected({ fallback = true })) do
    local args = command(item)
    args[#args + 1] = "--"
    args[#args + 1] = item.file
    if item.rename and (args[2] == "reset" or (args[2] == "add" and
      vim.system({ "git", "ls-files", "--error-unmatch", "--", item.rename }, { cwd = item.cwd }):wait().code == 0)) then
      args[#args + 1] = item.rename
    end
    local result = vim.system(args, { cwd = item.cwd, text = true }):wait()
    if result.code ~= 0 then
      vim.notify(result.stderr, vim.log.levels.ERROR)
      return
    end
  end
  picker:refresh()
end

function M.git_stage(picker)
  git_files(picker, function() return { "git", "add" } end)
end

function M.git_unstage(picker)
  git_files(picker, function() return { "git", "reset" } end)
end

function M.git_reset(picker)
  local items = picker:selected({ fallback = true })
  if #items == 0 then return end
  Snacks.picker.util.confirm("Reset " .. #items .. " file(s)?", function()
    git_files(picker, function(item)
      return item.status == "??" and { "git", "clean", "-f" } or { "git", "checkout", "HEAD" }
    end)
    vim.cmd("checktime")
  end)
end

function M.git_diff(picker, item)
  if not item then return end
  local path = Snacks.picker.util.path(item)
  picker:norm(function()
    picker:close()
    vim.cmd.edit(vim.fn.fnameescape(path))
    vim.cmd("CodeDiff file HEAD")
  end)
end

function M.git_status()
  local keys = {
    ["<c-s>"] = { "git_stage_files", mode = { "n", "i" } },
    ["<c-u>"] = { "git_unstage_files", mode = { "n", "i" } },
    ["<c-x>"] = { "git_reset_files", mode = { "n", "i" } },
  }
  return Snacks.picker.git_status({
    confirm = M.git_diff,
    actions = {
      git_stage_files = M.git_stage,
      git_unstage_files = M.git_unstage,
      git_reset_files = M.git_reset,
    },
    win = { input = { keys = keys }, list = { keys = keys } },
  })
end

return M
