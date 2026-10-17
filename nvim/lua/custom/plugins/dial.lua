return {
  "monaqa/dial.nvim",
  keys = {
    { "<C-a>", "<Plug>(dial-increment)", mode = { "n", "x" }, desc = "Increment value" },
    { "<C-x>", "<Plug>(dial-decrement)", mode = { "n", "x" }, desc = "Decrement value" },
    { "g<C-a>", "<Plug>(dial-g-increment)", mode = { "n", "x" }, desc = "Increment sequence" },
    { "g<C-x>", "<Plug>(dial-g-decrement)", mode = { "n", "x" }, desc = "Decrement sequence" },
  },
  config = function()
    local augend = require("dial.augend")
    require("dial.config").augends:register_group({
      default = {
        augend.date.alias["%Y-%m-%d"],
        augend.date.alias["%d.%m.%Y"],
        augend.semver.alias.semver,
        augend.integer.alias.hex,
        augend.integer.alias.decimal_int,
        augend.constant.alias.bool,
      },
    })
  end,
}
