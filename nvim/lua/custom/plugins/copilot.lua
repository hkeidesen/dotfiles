return {
  {
    "zbirenbaum/copilot.lua",
    cmd = "Copilot",
    event = "InsertEnter",
    opts = {
      suggestion = {
        enabled = true,
        auto_trigger = true,
        hide_during_completion = false, -- keep ghost text visible alongside the blink menu (<Tab> = Copilot first, <C-y> = blink; see completion.lua)
        debounce = 300, -- wait until typing pauses before requesting ghost text
        keymap = {
          accept = false, -- <Tab> is handled in blink's keymap (completion.lua)
          accept_word = "<C-l>", -- mirrors your old accept_line roughly
          accept_line = "<A-l>",
          next = "<A-]>",
          prev = "<A-[>",
          dismiss = "<C-e>",
        },
      },
      panel = { enabled = false }, -- the old :Copilot panel; blink + suggestion cover it
      filetypes = {
        -- inverse of a blocklist: explicit allow for filetypes you care about
        python = true,
        javascript = true,
        typescript = true,
        typescriptreact = true,
        javascriptreact = true,
        vue = true,
        lua = true,
        go = true,
        rust = true,
        cpp = true,
        c = true,
        sh = true,
        markdown = true, -- off by default in copilot.lua
        yaml = true, -- off by default in copilot.lua
        -- sensitive filetypes explicitly off
        gitcommit = false,
        gitrebase = false,
        ["."] = false, -- not a catch-all: unlisted filetypes stay enabled
      },
    },
  },
}
