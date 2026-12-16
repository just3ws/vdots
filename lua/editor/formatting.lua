-- lua/editor/formatting.lua — conform.nvim, set for the projects on this machine.
--
-- Ruby:  no conform formatter. ruby_lsp formats with the project's bundled
--        RuboCop, pinned with its plugins; a global rubocop would not match.
-- Prettier: on save only where the project configures it (a .prettierrc that
--        CI checks). A project with no Prettier config is left alone on save;
--        :Prettier still runs anywhere.
-- Shell: shfmt on <leader>f and :Format, not on save; zdots isn't shfmt-clean yet,
--        and a save shouldn't rewrite a whole file.
-- Go:    goimports, then gofmt. goimports runs the go command, so an untrusted
--        root keeps it on the installed Go (editor.trust go_env).

local M = {}

local function prettier()
  return { "prettierd", "prettier", stop_after_first = true }
end

M.by_ft = {
  lua = { "stylua" },
  go = { "goimports", "gofmt" },
  sh = { "shfmt" },
  bash = { "shfmt" },
  bats = { "shfmt" },
  javascript = prettier(),
  javascriptreact = prettier(),
  typescript = prettier(),
  typescriptreact = prettier(),
  json = prettier(),
  jsonc = prettier(),
  yaml = prettier(),
  css = prettier(),
  scss = prettier(),
  graphql = prettier(),
}

-- Filetypes formatted on request only.
M.manual_only = { sh = true, bash = true, bats = true, zsh = true }

M.prettier_configs = {
  ".prettierrc",
  ".prettierrc.json",
  ".prettierrc.yml",
  ".prettierrc.yaml",
  ".prettierrc.json5",
  ".prettierrc.js",
  ".prettierrc.cjs",
  ".prettierrc.mjs",
  ".prettierrc.toml",
  "prettier.config.js",
  "prettier.config.cjs",
  "prettier.config.mjs",
}

local function uses_prettier(ft)
  local chain = M.by_ft[ft]
  return chain ~= nil and chain[1] == "prettierd"
end

-- Ruby through ruby_lsp's RuboCop needs longer than the 500 ms the others get.
M.timeout_ms = { ruby = 3000 }

---format_on_save options for a buffer, or nil to skip.
---@param ft string
---@param prettier_config boolean whether the project has a Prettier config
---@return table?
function M.on_save(ft, prettier_config)
  if M.manual_only[ft] or vim.g.autoformat == false then
    return nil
  end
  if uses_prettier(ft) and not prettier_config then
    return nil
  end
  return { timeout_ms = M.timeout_ms[ft] or 500, lsp_format = "fallback" }
end

function M.setup()
  local conform = require "conform"
  conform.setup {
    formatters_by_ft = M.by_ft,
    formatters = {
      goimports = {
        env = function(_, ctx)
          local root = vim.fs.root(ctx.dirname, { "go.mod", ".git" }) or ctx.dirname
          return require("editor.trust").go_env(root)
        end,
      },
    },
    format_on_save = function(bufnr)
      if vim.b[bufnr].autoformat == false then
        return nil
      end
      local configured = vim.fs.root(bufnr, M.prettier_configs) ~= nil
      return M.on_save(vim.bo[bufnr].filetype, configured)
    end,
  }
  vim.api.nvim_create_user_command("FormatToggle", function(opts)
    if opts.bang then
      vim.b.autoformat = vim.b.autoformat == false
      vim.notify("Format on save (buffer): " .. tostring(vim.b.autoformat), vim.log.levels.INFO)
    else
      vim.g.autoformat = vim.g.autoformat == false
      vim.notify("Format on save: " .. tostring(vim.g.autoformat), vim.log.levels.INFO)
    end
  end, { bang = true, desc = "Toggle format on save (! for this buffer only)" })
end

return M
