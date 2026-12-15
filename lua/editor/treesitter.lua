local M = {}

-- Parsers Neovim doesn't bundle, installed by nvim-treesitter (main branch: an
-- installer and its queries, nothing more). Bundled: c, lua, markdown,
-- markdown_inline, query, vim, vimdoc. The list follows the work: Rails
-- (Ruby, ERB, HAML's HTML, JS, SCSS, GraphQL, YAML), TypeScript and JSON,
-- zdots (zsh, bash, Go, Make), git itself, and what render-markdown, snacks and
-- codecompanion parse inside Markdown (latex, regex, html).
M.parsers = {
  "bash",
  "css",
  "diff",
  "dockerfile",
  "embedded_template",
  "git_config",
  "git_rebase",
  "gitcommit",
  "gitignore",
  "go",
  "gomod",
  "gosum",
  "gotmpl",
  "gowork",
  "graphql",
  "html",
  "javascript",
  "jq",
  "jsdoc",
  "json",
  "latex",
  "make",
  "python",
  "regex",
  "ruby",
  "scss",
  "sql",
  "ssh_config",
  "toml",
  "tsx",
  "typescript",
  "xml",
  "yaml",
  "zsh",
}

-- Filetypes whose regex syntax stays on: vim-ruby, vim-rails and vim-endwise read
-- it, and treesitter highlighting turns it off. Their parsers still serve neotest,
-- textobjects and context.
M.regex_syntax = { ruby = true }

---Whether treesitter highlights this language.
---@param lang string
---@return boolean
function M.highlight(lang)
  return not M.regex_syntax[lang]
end

---Install any missing parser in M.parsers (async; already-installed ones are
---skipped). Needs a UI: headless and CI runs never download.
---@return boolean started
function M.install()
  if vim.env.CI or #vim.api.nvim_list_uis() == 0 then
    return false
  end
  local ok, ts = pcall(require, "nvim-treesitter")
  if not ok then
    return false
  end
  ts.install(M.parsers)
  return true
end

---Initialize native treesitter and apply Kanagawa Wave highlight overrides.
function M.setup()
  -- Neovim 0.12+ highlights natively; nvim-treesitter (main) only installs parsers and queries.
  -- Highlighting is enabled by default for many languages.
  -- For others, we can enable it via autocmd or globally.

  vim.treesitter.language.register("bash", "bats")

  -- Enable native treesitter highlighting globally (standard in 0.12+)
  vim.api.nvim_create_autocmd("FileType", {
    callback = function(args)
      local bufnr = args.buf
      local lang = vim.treesitter.language.get_lang(vim.bo[bufnr].filetype)
      if lang and M.highlight(lang) then
        pcall(vim.treesitter.start, bufnr, lang)
      end
    end,
  })

  local ts_textobjects_ok, ts_textobjects = pcall(require, "nvim-treesitter-textobjects")
  if ts_textobjects_ok then
    -- Note: Textobjects plugin now works directly with vim.treesitter in 0.12+
    ts_textobjects.setup {
      select = {
        enable = true,
        lookahead = true,
        keymaps = {
          ["af"] = "@function.outer",
          ["if"] = "@function.inner",
          ["ac"] = "@class.outer",
          ["ic"] = "@class.inner",
          ["ab"] = "@block.outer",
          ["ib"] = "@block.inner",
        },
      },
      move = {
        enable = true,
        set_jumps = true,
        goto_next_start = {
          ["]m"] = "@function.outer",
          ["]]"] = "@class.outer",
        },
        goto_next_end = {
          ["]M"] = "@function.outer",
          ["]["] = "@class.outer",
        },
        goto_previous_start = {
          ["[m"] = "@function.outer",
          ["[["] = "@class.outer",
        },
        goto_previous_end = {
          ["[M"] = "@function.outer",
          ["[]"] = "@class.outer",
        },
      },
    }
  end

  M.install()
  M.highlights()
end

---Apply the Kanagawa highlight overrides for the current background. Runs at
---setup and again whenever the colorscheme reloads (light or dark change).
function M.highlights()
  local kanagawa = require("ui.kanagawa").palette
  local set_hl = vim.api.nvim_set_hl

  -- --- Kanagawa Wave Highlight Overrides ---
  -- These still apply to Treesitter capture groups in 0.12
  local highlights = {
    ["@comment"] = { fg = kanagawa.gray, italic = true },
    ["@function"] = { fg = kanagawa.green, bold = true },
    ["@keyword"] = { fg = kanagawa.pink, bold = true },
    ["@string"] = { fg = kanagawa.yellow },
    ["@type"] = { fg = kanagawa.cyan },
    ["@variable"] = { fg = kanagawa.fg },
    ["@constant"] = { fg = kanagawa.purple },
    ["@tag"] = { fg = kanagawa.pink },
    ["@tag.attribute"] = { fg = kanagawa.orange },
    ["@tag.delimiter"] = { fg = kanagawa.fg },
    ["@error"] = { fg = kanagawa.red, bold = true },
    ["@warning"] = { fg = kanagawa.yellow },
    ["@todo"] = { fg = kanagawa.orange, bold = true },
  }

  for group, opts in pairs(highlights) do
    set_hl(0, group, opts)
  end
end

return M
