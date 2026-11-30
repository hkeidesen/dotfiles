return {
  {
    "esmuellert/codediff.nvim",
    dependencies = { "MunifTanjim/nui.nvim" },
    cmd = "CodeDiff",
    config = function()
      require("codediff").setup({})

      -- Bind after CodeDiff's asynchronous virtual-file load and render.
      vim.api.nvim_create_autocmd("User", {
        pattern = { "CodeDiffOpen", "CodeDiffVirtualFileLoaded" },
        group = vim.api.nvim_create_augroup("codediff_gitsigns", { clear = true }),
        callback = function()
          vim.schedule(function()
            vim.schedule(function()
              local lifecycle = require("codediff.ui.lifecycle")
              for _, tabpage in ipairs(vim.api.nvim_list_tabpages()) do
                local session = lifecycle.get_session(tabpage)
                if session and not session.panel and session.modified_revision == "WORKING" then
                  local _, bufnr = lifecycle.get_buffers(tabpage)
                  local gitsigns = require("gitsigns")
                  lifecycle.set_buf_keymap(tabpage, bufnr, "n", "<leader>hs", gitsigns.stage_hunk,
                    { silent = true, desc = "Stage/unstage hunk under cursor" }, { priority = 100 })
                  lifecycle.set_buf_keymap(tabpage, bufnr, "n", "<leader>hu", gitsigns.undo_stage_hunk,
                    { silent = true, desc = "Undo last hunk staging" }, { priority = 100 })
                end
              end
            end)
          end)
        end,
      })

      local function setup_diff_highlights()
        local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
        local accent = vim.api.nvim_get_hl(0, { name = "Function", link = false })
        local inactive = vim.api.nvim_get_hl(0, { name = "WinBarNC", link = false })
        vim.api.nvim_set_hl(0, "CodeDiffActiveWinBar", {
          fg = normal.bg,
          bg = accent.fg,
          bold = true,
        })
        vim.api.nvim_set_hl(0, "CodeDiffInactiveWinBar", {
          fg = normal.fg,
          bg = inactive.bg or normal.bg,
        })
        vim.api.nvim_set_hl(0, "CodeDiffSplitSeparator", { fg = accent.fg })
      end

      setup_diff_highlights()
      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("codediff_visuals", { clear = true }),
        callback = setup_diff_highlights,
      })

      -- Label both panes and highlight the active pane and their divider.
      local visual_group = vim.api.nvim_create_augroup("codediff_winbar_labels", { clear = true })
      local function update_diff_winbars()
        vim.schedule(function()
            local lifecycle = package.loaded["codediff.ui.lifecycle"]
            if not lifecycle then return end

            local tabpage = vim.api.nvim_get_current_tabpage()
            local original_win, modified_win = lifecycle.get_windows(tabpage)
            if original_win and vim.api.nvim_win_is_valid(original_win) then
              vim.wo[original_win].winbar = "  BASE · HEAD  "
              vim.wo[original_win].winhighlight = "WinBar:CodeDiffActiveWinBar,WinBarNC:CodeDiffInactiveWinBar,WinSeparator:CodeDiffSplitSeparator"
            end
            if modified_win and vim.api.nvim_win_is_valid(modified_win) then
              vim.wo[modified_win].winbar = "  WORKING TREE  "
              vim.wo[modified_win].winhighlight = "WinBar:CodeDiffActiveWinBar,WinBarNC:CodeDiffInactiveWinBar,WinSeparator:CodeDiffSplitSeparator"
            end

            local _, result_win = lifecycle.get_result(tabpage)
            if result_win and vim.api.nvim_win_is_valid(result_win) then
              vim.wo[result_win].winbar = " RESULT "
            end
          end)
      end

      vim.api.nvim_create_autocmd({ "BufWinEnter", "TabEnter", "WinEnter", "WinLeave" }, {
        group = visual_group,
        callback = update_diff_winbars,
      })
      vim.api.nvim_create_autocmd("User", {
        pattern = { "CodeDiffOpen", "CodeDiffClose" },
        group = visual_group,
        callback = update_diff_winbars,
      })
    end,
  },
}
