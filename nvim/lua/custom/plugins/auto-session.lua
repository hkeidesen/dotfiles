-- Per-directory sessions: plain `nvim` restores where you left off in this
-- directory. `nvim .` starts fresh but still saves, so the next plain `nvim`
-- gets that work back. `nvim <file>` starts fresh and doesn't overwrite it.
return {
  "rmagatti/auto-session",
  lazy = false,
  init = function()
    -- No terminal (restoring would relaunch e.g. Claude Code) and no blank
    -- windows; localoptions brings back each window's filetype and settings
    vim.o.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize,winpos,localoptions"
  end,
  opts = {
    args_allow_single_directory = false, -- `nvim .` skips restore...
    -- ...but still saves (only for a single directory arg, not `nvim <file>`)
    args_allow_files_auto_save = function()
      local argv = vim.fn.argv()
      -- oil turns the `.` arg into oil:///abs/path/
      return #argv == 1 and vim.fn.isdirectory((argv[1]:gsub("^oil://", ""))) == 1
    end,
  },
  config = function(_, opts)
    local auto_session = require("auto-session")
    auto_session.setup(opts)

    -- Also save while working, not only on exit: a Mac restart can kill nvim
    -- before VimLeavePre runs. Closing unsupported windows (terminals, oil) is
    -- only wanted for the exit save, so switch it off for these.
    vim.api.nvim_create_autocmd({ "FocusLost", "BufWritePost" }, {
      group = vim.api.nvim_create_augroup("AutoSessionCheckpoint", {}),
      callback = function()
        if vim.g.SessionLoad then
          return
        end
        local config = require("auto-session.config")
        local close = config.close_unsupported_windows
        config.close_unsupported_windows = false
        pcall(auto_session.auto_save_session)
        config.close_unsupported_windows = close
      end,
    })
  end,
}
