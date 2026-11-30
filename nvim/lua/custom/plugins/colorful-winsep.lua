return {
  {
    "nvim-zh/colorful-winsep.nvim",
    event = "WinLeave",
    opts = {
      border = "bold",
      indicator_for_2wins = { position = "center" },
      highlight = function()
        vim.api.nvim_set_hl(0, "ColorfulWinSep", { link = "Function" })
      end,
      animate = { enabled = false },
    },
  },
}
