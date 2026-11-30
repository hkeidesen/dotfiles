local M = {}
local snapshot

function M.send(picker)
  local search = picker.input.filter.search
  local opts = vim.deepcopy(picker.opts)
  local cwd = picker:cwd()
  require("snacks.picker.actions").qflist_all(picker)
  vim.cmd("cclose")
  snapshot = (opts.source == "grep" or opts.source == "grep_word") and search ~= "" and {
    search = search,
    opts = opts,
    cwd = cwd,
    entries = vim.fn.getqflist(),
    id = vim.fn.getqflist({ id = 0 }).id,
  } or nil
  require("trouble").open({ mode = "qflist" })
end

local function refresh()
  if not snapshot or vim.fn.getqflist({ id = 0 }).id ~= snapshot.id then return end
  local ok, trouble = pcall(require, "trouble")
  if not ok or not trouble.is_open({ mode = "qflist" }) then return end

  local opts = snapshot.opts
  local pattern, extra = Snacks.picker.util.parse(snapshot.search)
  local args = { "rg", "--json", "--smart-case", "--max-columns=500", "--max-columns-preview", "--glob=!.bare", "--glob=!.git" }
  for _, exclude in ipairs(opts.exclude or {}) do
    vim.list_extend(args, { "-g", "!" .. exclude })
  end
  args[#args + 1] = opts.hidden and "--hidden" or "--no-hidden"
  if opts.ignored then args[#args + 1] = "--no-ignore" end
  if opts.follow then args[#args + 1] = "-L" end
  if opts.regex == false then args[#args + 1] = "--fixed-strings" end
  for _, ft in ipairs(type(opts.ft) == "table" and opts.ft or { opts.ft }) do
    vim.list_extend(args, { "-t", ft })
  end
  for _, glob in ipairs(type(opts.glob) == "table" and opts.glob or { opts.glob }) do
    vim.list_extend(args, { "-g", glob })
  end
  vim.list_extend(args, opts.args or {})
  vim.list_extend(args, extra)
  vim.list_extend(args, { "--", pattern })
  vim.list_extend(args, opts.dirs or {})
  local result = vim.system(args, { cwd = snapshot.cwd, text = true }):wait()
  if result.code > 1 then return end

  local fresh_by_file = {}
  for line in (result.stdout or ""):gmatch("[^\n]+") do
    local record = vim.json.decode(line)
    if record.type == "match" and record.data.path.text and record.data.lines.text then
      local data = record.data
      local path = data.path.text
      if path:sub(1, 1) ~= "/" then path = snapshot.cwd .. "/" .. path end
      path = vim.uv.fs_realpath(path) or vim.fs.normalize(path)
      fresh_by_file[path] = fresh_by_file[path] or {}
      for _, match in ipairs(data.submatches) do
        table.insert(fresh_by_file[path], {
          lnum = data.line_number,
          col = match.start + 1,
          text = vim.trim(data.lines.text),
        })
      end
    end
  end

  local entries = {}
  for _, entry in ipairs(snapshot.entries) do
    local name = entry.filename or vim.api.nvim_buf_get_name(entry.bufnr)
    local pool = fresh_by_file[vim.uv.fs_realpath(name) or vim.fs.normalize(name)] or {}
    local matched
    for i, fresh in ipairs(pool) do
      if fresh.text == vim.trim(entry.text or "") then
        matched = table.remove(pool, i)
        break
      end
    end
    entries[#entries + 1] = {
      filename = name,
      lnum = matched and matched.lnum or entry.lnum,
      col = matched and matched.col or entry.col,
      text = matched and matched.text or entry.text,
      type = matched and "" or "W",
    }
  end
  vim.fn.setqflist({}, "r", { id = snapshot.id, items = entries, title = "rg: " .. snapshot.search })
  trouble.refresh({ mode = "qflist" })
end

function M.setup()
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = vim.api.nvim_create_augroup("PickerRegrepOnSave", { clear = true }),
    callback = refresh,
  })
end

return M
