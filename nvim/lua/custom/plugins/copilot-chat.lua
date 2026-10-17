return {
  {
    "CopilotC-Nvim/CopilotChat.nvim",
    cmd = "CopilotChat",
    dependencies = {
      "zbirenbaum/copilot.lua",
      { "nvim-lua/plenary.nvim", branch = "master" },
    },
    opts = {
      window = {
        layout = "vertical",
        width = 0.4,
      },
      -- gpt-5-mini (the plugin default) isn't offered on this account; "auto"
      -- lets Copilot pick whatever model the account has access to.
      model = "auto",
    },
  },
}
