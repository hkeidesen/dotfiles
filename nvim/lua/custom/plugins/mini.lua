return {
  "echasnovski/mini.nvim",
  version = false,
  lazy = false,
  priority = 1000,
  config = function()
    require("mini.icons").setup()
    require("mini.ai").setup({ n_lines = 500 })
    require("mini.surround").setup()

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
    for _, mode in ipairs({ "n", "x" }) do
      local mapping = vim.fn.maparg("gS", mode, false, true)
      mapping.desc = "Toggle split/join arguments (line wrapping)"
      vim.fn.mapset(mode, false, mapping)
    end
  end,
}
