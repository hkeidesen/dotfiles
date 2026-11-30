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
    config = function()
      vim.o.background = "dark"
      vim.o.termguicolors = true
    end,
  },
  {
    "rebelot/kanagawa.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.o.background = "dark"
      vim.o.termguicolors = true
      require("kanagawa").setup({
        background = { dark = "dragon", light = "lotus" },
        -- transparent statusline: show the terminal background behind it
        overrides = function()
          return {
            StatusLine = { bg = "none" },
            StatusLineNC = { bg = "none" },
          }
        end,
      })
      vim.cmd.colorscheme("kanagawa")
    end,
  },
}
