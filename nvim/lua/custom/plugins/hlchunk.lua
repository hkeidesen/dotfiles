return {
  {
    "shellRaining/hlchunk.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require("hlchunk").setup({
        chunk = {
          enable = true,
          chars = {
            vertical = "│",
          },

          style = { { link = "Whitespace" } },
        },
        line_num = {
          enable = true,
          style = { { link = "CursorLineNr" } },
        },
      })
    end,
  },
}
