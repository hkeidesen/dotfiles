return {
  {
    "rose-pine/neovim",
    name = "rose-pine",
    config = function()
      vim.o.background = "dark"
      vim.o.termguicolors = true
    end,
  },
  {
    "mcauley-penney/techbase.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.o.background = "dark"
      vim.o.termguicolors = true
      vim.cmd.colorscheme("entryway")
    end,
  },
}
