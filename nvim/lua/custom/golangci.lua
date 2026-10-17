-- A project's golangci-lint config is the source of truth for how its Go code is linted and
-- formatted. Linting and formatting both look it up here so they agree on when to defer to it.
local M = {}

local config_names = { ".golangci.yml", ".golangci.yaml", ".golangci.toml", ".golangci.json" }

function M.find_config(dir)
  return vim.fs.find(config_names, { path = dir, upward = true })[1]
end

return M
