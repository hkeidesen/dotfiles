return {
  "rachartier/tiny-glimmer.nvim",
  event = "VeryLazy",
  opts = {
    autoreload = true,
    overwrite = {
      yank = { enabled = false },
      search = { enabled = false },
      paste = { enabled = true, default_animation = "fade" },
      undo = { enabled = true, default_animation = "fade" },
      redo = { enabled = true, default_animation = "fade" },
    },
    animations = {
      fade = { min_duration = 200, max_duration = 200 },
    },
  },
}
