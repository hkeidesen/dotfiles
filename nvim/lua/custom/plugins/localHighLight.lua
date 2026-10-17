return {
  {
    "tzachar/local-highlight.nvim",
    dependencies = {
      "folke/snacks.nvim",
    },
    config = function()
      require("local-highlight").setup({
        disable_file_types = { "terminal" },
        hlgroup = "LspReferenceText",
        -- Animation caches colors at setup instead of following colorscheme changes.
        animate = { enabled = false },
      })
    end,
  },
}
