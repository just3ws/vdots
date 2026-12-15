-- lua/editor/mason.lua — editor-only tool provisioning.
--
-- Tool-source split (one source of truth per tool):
--   * Mason  — tools used ONLY inside Neovim: the LSP servers below.
--   * zdots Brewfile — everything the shell or CI also runs: stylua, selene,
--     luacheck, shellcheck, shfmt, prettier(d), rubocop, standardrb, ...
--
-- Headless / CI runs skip Mason entirely — no editor, no need for servers,
-- and no point triggering async downloads on a throwaway runner.

local M = {}

-- Mason package names (not lspconfig names). Mirrors editor.lsp.servers, minus
-- ruby_lsp (the project's bundle) and tsc (TypeScript 7's own server, in the
-- project's node_modules).
M.servers = {
  "lua-language-server",
  "gopls",
  "yaml-language-server",
  "bash-language-server", -- zdots's bash and bats; runs shellcheck from the Brewfile
  "marksman", -- Markdown, everywhere
  "vtsls", -- JavaScript and TypeScript before 7
}

function M.setup()
  if vim.env.CI or #vim.api.nvim_list_uis() == 0 then
    return
  end
  local ok, mason = pcall(require, "mason")
  if not ok then
    return
  end
  mason.setup { PATH = "prepend" } -- put mason/bin ahead of $PATH before vim.lsp.enable

  local ok_i, installer = pcall(require, "mason-tool-installer")
  if ok_i then
    installer.setup { ensure_installed = M.servers, run_on_start = true }
  end
end

return M
