return {
  "echasnovski/mini.nvim",
  version = false,
  lazy = false,
  priority = 1000,
  config = function()
    require("mini.icons").setup()
    require("mini.ai").setup({ n_lines = 500 })
    require("mini.surround").setup()
    require("mini.sessions").setup()

    local splitjoin = require("mini.splitjoin")
    local add_comma = splitjoin.gen_hook.add_trailing_separator()
    local del_comma = splitjoin.gen_hook.del_trailing_separator()
    splitjoin.setup({
      split = {
        hooks_post = {
          function(positions)
            return vim.bo.filetype == "go" and add_comma(positions) or positions
          end,
        },
      },
      join = {
        hooks_post = {
          function(positions)
            return vim.bo.filetype == "go" and del_comma(positions) or positions
          end,
        },
      },
    })

    vim.api.nvim_create_autocmd("VimLeavePre", {
      callback = function()
        MiniSessions.write("last", { force = true })
      end,
    })
  end,
}
