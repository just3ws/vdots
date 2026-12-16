-- lua/editor/health.lua — :checkhealth editor: every tool the config calls, and where it comes from.
--
-- One source per tool (AGENTS.md): Mason for the language servers, the zdots
-- Brewfile for formatters and linters the shell also runs, and the project
-- itself for tools that load its code (they also wait for :VdotsTrust).
-- The list is read from editor.formatting, editor.linting and editor.mason, so
-- it can't drift from what the config runs.

local M = {}

-- Sources: brew, go, mason, project, extension (the work layer's own linters).
-- Tools that come from the project, not the machine.
local PROJECT = { haml_lint = true, eslint = true, stylelint = true }
-- Tools that come with Go itself (mise), not the Brewfile.
local GO = { gofmt = true }
-- nvim-lint and conform names whose command differs.
local BIN = { golangcilint = "golangci-lint", haml_lint = "haml-lint" }

local function add(rows, seen, name, source, ft)
  local bin = BIN[name] or name
  local row = seen[bin]
  if not row then
    row = { name = bin, source = source, filetypes = {} }
    seen[bin] = row
    rows[#rows + 1] = row
  end
  if ft and not vim.tbl_contains(row.filetypes, ft) then
    table.insert(row.filetypes, ft)
  end
end

local function source_of(name)
  return PROJECT[name] and "project" or GO[name] and "go" or "brew"
end

---Every tool the config calls: { name, source = brew|go|mason|project, filetypes }.
---@return table[]
function M.rows()
  local rows, seen = {}, {}
  for ft, list in pairs(require("editor.formatting").by_ft) do
    for _, name in ipairs(list) do
      if type(name) == "string" then
        add(rows, seen, name, source_of(name), ft)
      end
    end
  end
  local defaults = require("editor.linting").defaults
  local ok_lint, lint = pcall(require, "lint")
  local by_ft = ok_lint and lint.linters_by_ft or defaults
  for ft, list in pairs(by_ft) do
    for _, name in ipairs(list) do
      if vim.tbl_contains(defaults[ft] or {}, name) then
        add(rows, seen, name, source_of(name), ft)
      else
        local cmd = ok_lint and lint.linters[name] and lint.linters[name].cmd
        add(rows, seen, type(cmd) == "string" and cmd or name, "extension", ft)
      end
    end
  end
  add(rows, seen, "shellcheck", "brew", "sh") -- bashls runs it
  add(rows, seen, "dlv", "brew", "go") -- nvim-dap-go
  for _, server in ipairs(require("editor.mason").servers) do
    add(rows, seen, server, "mason")
  end
  add(rows, seen, "ruby-lsp", "project", "ruby") -- the project's bundle
  add(rows, seen, "tsc", "project", "typescript") -- TypeScript 7's own server
  for _, row in ipairs(rows) do
    table.sort(row.filetypes)
  end
  table.sort(rows, function(a, b)
    return a.source == b.source and a.name < b.name or a.source < b.source
  end)
  return rows
end

local function found(row)
  if row.source == "mason" then
    return vim.uv.fs_stat(vim.fn.stdpath "data" .. "/mason/bin/" .. row.name) ~= nil
  end
  return vim.fn.executable(row.name) == 1
end

function M.check()
  local h = vim.health
  local heading = {
    brew = "Brewfile (zdots)",
    go = "Go toolchain (mise)",
    mason = "Language servers (Mason)",
    project = "The project's own (needs :VdotsTrust)",
    extension = "Added by the work extension",
  }
  local current
  for _, row in ipairs(M.rows()) do
    if row.source ~= current then
      current = row.source
      h.start(heading[current])
    end
    local fts = #row.filetypes > 0 and (" (" .. table.concat(row.filetypes, ", ") .. ")") or ""
    if found(row) then
      h.ok(row.name .. fts)
    elseif row.source == "project" then
      h.info(row.name .. fts .. ": not on PATH; found per project when it's installed there")
    else
      h.warn(
        row.name .. fts .. ": not found",
        row.source == "brew" and "brew bundle in ~/.config/zsh" or nil
      )
    end
  end

  h.start "Trust and the work extension"
  local root = vim.fs.root(0, { "Gemfile", "package.json", "go.mod", ".git" }) or vim.fn.getcwd()
  if require("editor.trust").trusted(root) then
    h.ok("Trusted: " .. root)
  else
    h.info("Not trusted: " .. root .. " (its own tools stay off; :VdotsTrust turns them on)")
  end
  local ext = require "editor.workext"
  if ext.loaded then
    h.ok("Work extension loaded: " .. ext.loaded)
  else
    h.info "No work extension (a personal machine)"
  end
end

return M
