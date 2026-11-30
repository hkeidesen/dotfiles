return {
  {
    "folke/sidekick.nvim",
    dependencies = { "folke/snacks.nvim" },
    opts = {
      nes = { enabled = false },
      copilot = { status = { level = vim.log.levels.OFF } },
      cli = {
        picker = "fzf-lua",
        mux = { backend = "tmux", enabled = true },
        -- Keep conversation output in tmux history for Sidekick's scrollback viewer.
        tools = {
          claude = {
            native_scroll = false,
            env = { CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN = "1" },
          },
          codex = { cmd = { "codex", "--no-alt-screen" }, native_scroll = false },
        },
        prompts = {
          pair_navigator = table.concat({
            "Act as my navigator. I am writing the code.",
            "Review this context and suggest the next small step.",
            "Point out concrete risks and question assumptions.",
            "Do not edit files.",
            "{this}",
          }, "\n"),
          pair_driver = table.concat({
            "Take the driver role for this task.",
            "Follow repository instructions and existing patterns.",
            "Make the smallest scoped change and verify it.",
            "Explain what changed and what remains uncertain.",
            "{this}",
          }, "\n"),
          pair_review = table.concat({
            "Review my current git diff without editing files.",
            "Focus on bugs, regressions, and missing edge cases.",
            "Give file and line references and explain the impact.",
          }, "\n"),
          pair_debug = table.concat({
            "Help me investigate these diagnostics.",
            "Separate evidence from hypotheses.",
            "Suggest the smallest check that distinguishes likely causes.",
            "Do not edit files yet.",
            "{file}",
            "{diagnostics}",
          }, "\n"),
          pair_quickfix = table.concat({
            "Use these quickfix entries as investigation context.",
            "Identify the common cause before proposing changes.",
            "{quickfix}",
          }, "\n"),
        },
      },
    },
    keys = {
      {
        "<c-.>",
        function() require("sidekick.cli").focus() end,
        mode = { "n", "t", "i", "x" },
        desc = "Focus Sidekick",
      },
      {
        "<leader>aS",
        function() require("sidekick.cli").select({ filter = { installed = true } }) end,
        desc = "Select Sidekick AI CLI",
      },
      {
        "<leader>at",
        function() require("sidekick.cli").toggle() end,
        desc = "Toggle Sidekick",
      },
      {
        "<leader>av",
        function() require("sidekick.cli").send({ msg = "{selection}" }) end,
        mode = "x",
        desc = "Send Selection to Sidekick",
      },
      {
        "<leader>ap",
        function() require("sidekick.cli").prompt() end,
        mode = { "n", "x" },
        desc = "Sidekick Prompt",
      },
    },
  },
}
