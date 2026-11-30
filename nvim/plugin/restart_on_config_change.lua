-- Restart nvim when a config .lua file changes, so new plugin opts actually apply
-- (lazy's own change detection only re-reads specs, it never re-runs setup).
-- `:restart` saves and restores the session; sidekick's Claude lives in tmux and
-- reattaches. With unsaved buffers it waits for <leader>R instead.

local DEBOUNCE_MS = 300

local function has_unsaved()
  return vim.iter(vim.api.nvim_list_bufs()):any(function(buf)
    return vim.bo[buf].modified
  end)
end

local function restart()
  if has_unsaved() then
    vim.notify("Config changed: save your buffers, then <leader>R to restart", vim.log.levels.WARN)
    return
  end
  vim.cmd.restart()
end

vim.keymap.set("n", "<leader>R", restart, { desc = "Restart nvim (reload config)" })

-- No UI means nothing would reattach after a restart (headless runs, scripts)
if #vim.api.nvim_list_uis() == 0 then
  return
end

local config_dir = vim.uv.fs_realpath(vim.fn.stdpath("config"))
local timer = assert(vim.uv.new_timer())
local watcher = assert(vim.uv.new_fs_event())

watcher:start(config_dir, { recursive = true }, function(err, filename)
  if err or not filename or not filename:match("%.lua$") then
    return
  end
  timer:stop()
  timer:start(DEBOUNCE_MS, 0, vim.schedule_wrap(restart))
end)
