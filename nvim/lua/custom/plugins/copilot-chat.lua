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
      model = "gpt-6-luna",
    },
  },
}
