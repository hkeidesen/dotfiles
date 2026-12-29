-- Keeps Mason from retrying, and failing, installs this machine cannot do.
-- These dotfiles are shared between machines, and not all of them have Go,
-- Node, .NET or a Python that can create virtualenvs. A tool left out here is
-- picked up on the next start after its toolchain is installed.
local M = {}

local function has(cmd)
  return function()
    return vim.fn.executable(cmd) == 1
  end
end

-- Debian/Ubuntu ship python3 without ensurepip unless python3-venv is installed.
local function has_python_venv()
  return vim.fn.executable("python3") == 1
    and vim.system({ "python3", "-c", "import ensurepip" }):wait().code == 0
end

-- Name used in ensure_installed -> executable it provides + what installs it.
-- Tools not listed are prebuilt downloads and need no toolchain.
local needs = {
  basedpyright = { bin = "basedpyright-langserver", check = has_python_venv },
  biome = { bin = "biome", check = has("npm") },
  csharpier = { bin = "csharpier", check = has("dotnet") },
  cssls = { bin = "vscode-css-language-server", check = has("npm") },
  delve = { bin = "dlv", check = has("go") },
  eslint = { bin = "vscode-eslint-language-server", check = has("npm") },
  gopls = { bin = "gopls", check = has("go") },
  html = { bin = "vscode-html-language-server", check = has("npm") },
  jsonls = { bin = "vscode-json-language-server", check = has("npm") },
  prettier = { bin = "prettier", check = has("npm") },
  ["sql-formatter"] = { bin = "sql-formatter", check = has("npm") },
  sqls = { bin = "sqls", check = has("go") },
  vtsls = { bin = "vtsls", check = has("npm") },
  vue_ls = { bin = "vue-language-server", check = has("npm") },
  yamlls = { bin = "yaml-language-server", check = has("npm") },
}

--- Names from `tools` that are already installed or can be installed here.
function M.installable(tools)
  return vim.tbl_filter(function(name)
    local need = needs[name]
    return not need or vim.fn.executable(need.bin) == 1 or need.check()
  end, tools)
end

return M
