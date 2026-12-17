-- lua/editor/linting.lua — nvim-lint for what the language servers don't cover.
--
-- RuboCop runs inside ruby_lsp and shellcheck inside bashls, so neither is here.
-- Each linter runs only when its tool is there for the buffer's project: a
-- missing tool is skipped, never an error on every save. The ones that load the
-- project's code (haml-lint, eslint, stylelint, golangci-lint) also need the
-- root trusted (editor.trust, :VdotsTrust).

local M = {}

M.by_ft = {
  lua = { "selene" },
  zsh = { "zsh" },
  haml = { "haml_lint" },
  go = { "golangcilint" },
  javascript = { "eslint" },
  javascriptreact = { "eslint" },
  css = { "stylelint" },
  scss = { "stylelint" },
  yaml = { "actionlint" },
}

-- vdots's own list; anything else in lint.linters_by_ft came from the work extension.
M.defaults = vim.deepcopy(M.by_ft)

local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

local function trusted(root)
  return require("editor.trust").trusted(root)
end

local function bundles(root, gem)
  local ok, lines = pcall(vim.fn.readfile, root .. "/Gemfile.lock")
  return ok
    and vim.iter(lines):any(function(l)
      return l:find("^    " .. gem .. " ") ~= nil
    end)
end

-- Linters whose check is more than "is its command on PATH", given the project
-- root and file. Each check is the whole answer for its linter.
M.requires = {
  selene = function(root)
    return exists(root .. "/selene.toml")
  end,
  -- Project-local: they load the project's code, so the root must be trusted.
  haml_lint = function(root)
    return trusted(root) and vim.fn.executable "bundle" == 1 and bundles(root, "haml_lint")
  end,
  eslint = function(root)
    return trusted(root) and exists(root .. "/node_modules/.bin/eslint")
  end,
  stylelint = function(root)
    return trusted(root) and exists(root .. "/node_modules/.bin/stylelint")
  end,
  -- The binary is the Brewfile's, but it loads the project's config and plugins,
  -- and go.mod's toolchain line would download and run another Go.
  golangcilint = function(root)
    return trusted(root) and vim.fn.executable "golangci-lint" == 1
  end,
  actionlint = function(_, path)
    return vim.fn.executable "actionlint" == 1 and (path or ""):find "/%.github/workflows/" ~= nil
  end,
}

local function command_of(linter)
  local cmd = type(linter) == "function" and linter().cmd or linter.cmd
  if type(cmd) == "function" then
    cmd = cmd()
  end
  return cmd
end

---The linters from `names` that can run for this project and file.
---@param names string[]
---@param root string
---@param path? string
---@return string[]
function M.runnable(names, root, path)
  local linters = require("lint").linters
  return vim.tbl_filter(function(name)
    local linter = linters[name]
    if not linter then
      return false
    end
    local needs = M.requires[name]
    if needs then
      return needs(root, path)
    end
    return vim.fn.executable(command_of(linter) or "") == 1
  end, names)
end

local SEVERITY = {
  error = vim.diagnostic.severity.ERROR,
  warning = vim.diagnostic.severity.WARN,
}

---haml-lint's JSON reporter output → diagnostics.
---@param output string
---@return vim.Diagnostic[]
function M.parse_haml_lint(output)
  local ok, report = pcall(vim.json.decode, output)
  if not ok or type(report) ~= "table" then
    return {}
  end
  local diagnostics = {}
  for _, file in ipairs(report.files or {}) do
    for _, offense in ipairs(file.offenses or {}) do
      local line = math.max(((offense.location or {}).line or 1) - 1, 0)
      diagnostics[#diagnostics + 1] = {
        lnum = line,
        col = 0,
        message = offense.message,
        code = offense.linter_name,
        severity = SEVERITY[offense.severity] or vim.diagnostic.severity.INFO,
        source = "haml-lint",
      }
    end
  end
  return diagnostics
end

local function haml_lint()
  return {
    cmd = "bundle",
    args = { "exec", "haml-lint", "--reporter", "json" },
    stdin = false,
    append_fname = true,
    ignore_exitcode = true,
    parser = M.parse_haml_lint,
  }
end

local ROOT_MARKERS = { "Gemfile", "package.json", "go.mod", "selene.toml", ".git" }

function M.setup()
  local lint = require "lint"
  lint.linters.haml_lint = haml_lint()
  lint.linters_by_ft = M.by_ft
  -- FileType, not BufReadPost: on a read, filetype detection runs after BufReadPost.
  vim.api.nvim_create_autocmd({ "FileType", "BufWritePost" }, {
    group = vim.api.nvim_create_augroup("lint", { clear = true }),
    callback = function(args)
      local names = lint.linters_by_ft[vim.bo[args.buf].filetype]
      if not names then
        return
      end
      local path = vim.api.nvim_buf_get_name(args.buf)
      local root = vim.fs.root(args.buf, ROOT_MARKERS) or vim.fn.getcwd()
      local runnable = M.runnable(names, root, path)
      if #runnable > 0 then
        lint.try_lint(runnable, { cwd = root })
      end
    end,
  })
end

return M
