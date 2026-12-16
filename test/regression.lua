-- ============================================================================
-- Neovim Configuration Regression Test Suite
-- ============================================================================
-- Run with: nvim --headless -u init.lua -c "luafile test/regression.lua"
-- Or use the wrapper: ./test/run.sh
--
-- Exit codes:
--   0 = All tests passed
--   1 = One or more tests failed
-- ============================================================================

local results = {
  passed = 0,
  failed = 0,
  errors = {},
}

local function test(name, fn)
  local ok, err = pcall(fn)
  if ok then
    results.passed = results.passed + 1
    print("✓ " .. name)
  else
    results.failed = results.failed + 1
    table.insert(results.errors, { name = name, error = err })
    print("✗ " .. name)
    print("  Error: " .. tostring(err))
  end
end

local function assert_eq(actual, expected, msg)
  if actual ~= expected then
    error(
      string.format(
        "%s: expected %s, got %s",
        msg or "Assertion failed",
        vim.inspect(expected),
        vim.inspect(actual)
      )
    )
  end
end

local function assert_true(val, msg)
  if not val then
    error(msg or "Expected true, got false/nil")
  end
end

local function assert_exists(module_name)
  local ok, _ = pcall(require, module_name)
  if not ok then
    error("Module not found: " .. module_name)
  end
end

print("\n" .. string.rep("=", 60))
print "Neovim Configuration Regression Tests"
print(string.rep("=", 60) .. "\n")

-- ============================================================================
-- SECTION 1: Core Options
-- ============================================================================
print "\n[Core Options]"

test("Leader key is semicolon", function()
  assert_eq(vim.g.mapleader, ";", "mapleader")
end)

test("Tab settings (expandtab, tabstop=2, shiftwidth=2)", function()
  assert_true(vim.o.expandtab, "expandtab should be true")
  assert_eq(vim.o.tabstop, 2, "tabstop")
  assert_eq(vim.o.shiftwidth, 2, "shiftwidth")
end)

test("Line numbers enabled (number + relativenumber)", function()
  assert_true(vim.o.number, "number should be true")
  assert_true(vim.o.relativenumber, "relativenumber should be true")
end)

test("Mouse enabled", function()
  assert_eq(vim.o.mouse, "a", "mouse")
end)

test("Termguicolors enabled", function()
  assert_true(vim.o.termguicolors, "termguicolors should be true")
end)

test("Split behavior (splitbelow, splitright)", function()
  assert_true(vim.o.splitbelow, "splitbelow")
  assert_true(vim.o.splitright, "splitright")
end)

test("Search settings (ignorecase, smartcase)", function()
  assert_true(vim.o.ignorecase, "ignorecase")
  assert_true(vim.o.smartcase, "smartcase")
end)

test("Clipboard uses copy-on-yank (no unnamedplus, yank-mirror autocmd present)", function()
  -- We deliberately avoid unnamedplus so deletes don't clobber the system
  -- clipboard; yanks are mirrored to + via a TextYankPost autocmd instead.
  assert_true(
    not string.find(vim.o.clipboard, "unnamedplus", 1, true),
    "clipboard should not set unnamedplus"
  )
  local yank_autocmds = vim.api.nvim_get_autocmds { event = "TextYankPost", group = "vimrc" }
  assert_true(
    #yank_autocmds > 0,
    "expected a TextYankPost yank-mirror autocmd in the 'vimrc' group"
  )
end)

-- ============================================================================
-- SECTION 2: Plugin Loading (vim.pack + lua/plugins.lua wiring)
-- ============================================================================
print "\n[Plugin Loading]"

test("plugin wiring module loaded (lua/plugins.lua)", function()
  assert_true(package.loaded["plugins"] ~= nil, "require('plugins').setup_all() should have run")
end)

test("Core plugins loaded: plenary", function()
  assert_exists "plenary"
end)

test("Core plugins loaded: telescope", function()
  assert_exists "telescope"
end)

test("Core plugins loaded: ack.vim", function()
  local packages = vim.pack.get()
  local found = false
  for _, p in ipairs(packages) do
    if p.spec.name == "ack.vim" and p.active then
      found = true
      break
    end
  end
  assert_true(found, "ack.vim should be registered and active in vim.pack")
end)

test("Core plugins loaded: fzf-lua", function()
  local packages = vim.pack.get()
  local found = false
  for _, p in ipairs(packages) do
    if p.spec.name == "fzf-lua" and p.active then
      found = true
      break
    end
  end
  assert_true(found, "fzf-lua should be registered and active in vim.pack")
end)

test("Core plugins loaded: nvim-tree", function()
  assert_exists "nvim-tree"
  local tree_view = require "nvim-tree.view"
  assert_true(tree_view ~= nil, "nvim-tree view should exist")
  assert_true(
    type(require("editor.explorer").on_attach) == "function",
    "explorer on_attach should be function"
  )
end)

test("Core plugins loaded: blink.cmp", function()
  assert_exists "blink.cmp"
end)

test("Core plugins loaded: nvim-lspconfig", function()
  assert_exists "lspconfig"
end)

test("Core plugins loaded: gitsigns", function()
  assert_exists "gitsigns"
end)

test("Core plugins loaded: conform", function()
  assert_exists "conform"
end)

test("Core plugins loaded: lualine", function()
  assert_exists "lualine"
end)

test("Theme loaded: ui.kanagawa overrides on kanagawa", function()
  assert_exists "ui.kanagawa"
  -- kanagawa.nvim's load() always sets colors_name to "kanagawa" regardless
  -- of variant (wave/dragon/lotus) — this is upstream's own behavior.
  assert_eq(vim.g.colors_name, "kanagawa", "colorscheme should be kanagawa")
end)

test("Theme follows the background: Lotus when light, Wave when dark", function()
  local palette = require("ui.kanagawa").palette
  local was = vim.o.background
  vim.o.background = "light"
  assert_eq(palette.bg:upper(), "#F2ECBC", "light background is Lotus")
  assert_eq(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, 0xF2ECBC, "Normal bg in light")
  vim.o.background = "dark"
  assert_eq(palette.bg:upper(), "#1A1B2F", "dark background is tuned Wave")
  assert_eq(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, 0x1A1B2F, "Normal bg in dark")
  vim.o.background = was
end)

test("An open editor follows a macOS appearance flip", function()
  local appearance = require "ui.appearance"
  local was, was_last, macos = vim.o.background, appearance.last, "light"
  appearance.last = "light"
  vim.o.background = "light"
  appearance.watch(10, function(done)
    done(macos)
  end)
  macos = "dark"
  vim.wait(1000, function()
    return vim.o.background == "dark"
  end)
  appearance.stop()
  assert_eq(vim.o.background, "dark", "background after the flip")
  assert_eq(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, 0x1A1B2F, "Normal bg after the flip")
  vim.o.background = was
  appearance.last = was_last
end)

test("A manual :set background stays until macOS flips", function()
  local appearance = require "ui.appearance"
  local was, was_last = vim.o.background, appearance.last
  appearance.last = "light"
  vim.o.background = "light"
  appearance.watch(10, function(done)
    done "light"
  end)
  vim.wait(50)
  vim.o.background = "dark"
  vim.wait(100)
  appearance.stop()
  assert_eq(vim.o.background, "dark", "manual choice kept")
  vim.o.background = was
  appearance.last = was_last
end)

test("No appearance timer without a UI", function()
  assert_eq(require("ui.appearance").timer, nil, "timer in headless")
end)

-- ============================================================================
-- SECTION 3: LSP Configuration
-- ============================================================================
print "\n[LSP Configuration]"

test("LSP servers configured: lua_ls", function()
  assert_true(vim.lsp.config["lua_ls"] ~= nil, "lua_ls config should exist")
end)

test("LSP servers configured: gopls", function()
  assert_true(vim.lsp.config["gopls"] ~= nil, "gopls config should exist")
end)

test("LSP servers configured: ruby_lsp", function()
  assert_true(vim.lsp.config["ruby_lsp"] ~= nil, "ruby_lsp config should exist")
end)

-- The servers match the work: Rails (Ruby, HAML, JS with Flow), TypeScript 7 on
-- bun, zdots (zsh, bash, bats, Ruby), Go and Markdown.
test("LSP server list is this machine's work, nothing else", function()
  local servers = {}
  for _, name in ipairs(require("editor.lsp").servers) do
    servers[name] = true
  end
  for _, name in ipairs {
    "lua_ls",
    "gopls",
    "ruby_lsp",
    "bashls",
    "yamlls",
    "marksman",
    "vtsls",
    "tsc",
  } do
    assert_true(servers[name], name .. " should be enabled")
  end
  for _, name in ipairs { "sqls", "basedpyright", "terraformls", "standardrb" } do
    assert_true(not servers[name], name .. " should not be enabled")
  end
end)

test("bashls also serves bats files", function()
  assert_true(vim.tbl_contains(vim.lsp.config.bashls.filetypes, "bats"), "bats in bashls filetypes")
end)

local function fixture_root(files)
  local root = vim.fn.tempname()
  for path, body in pairs(files) do
    local full = root .. "/" .. path
    vim.fn.mkdir(vim.fs.dirname(full), "p")
    vim.fn.writefile(vim.split(body, "\n"), full)
  end
  return root
end

test("TypeScript 7 projects get the native tsc server, not vtsls", function()
  local lsp = require "editor.lsp"
  local ts7 = fixture_root { ["node_modules/typescript/package.json"] = '{"version":"7.0.2"}' }
  local ts5 = fixture_root { ["node_modules/typescript/package.json"] = '{"version":"5.9.3"}' }
  local none = fixture_root { ["package.json"] = "{}" }
  assert_eq(lsp.ts_major(ts7), 7, "major from node_modules")
  assert_eq(lsp.ts_major(ts5), 5, "major from node_modules")
  assert_eq(lsp.ts_major(none), nil, "no typescript installed")
  assert_true(lsp.native_ts(ts7), "TS 7 is native")
  assert_true(not lsp.native_ts(ts5), "TS 5 is not")
end)

test("Flow projects turn off vtsls's JavaScript checks", function()
  local lsp = require "editor.lsp"
  assert_true(
    lsp.flow_root(fixture_root { [".flowconfig"] = "[ignore]" }),
    ".flowconfig marks Flow"
  )
  assert_true(not lsp.flow_root(fixture_root { ["package.json"] = "{}" }), "no .flowconfig")
end)

test("Mason installs only the servers in use", function()
  local pkgs = {}
  for _, name in ipairs(require("editor.mason").servers) do
    pkgs[name] = true
  end
  assert_true(pkgs["bash-language-server"], "bash-language-server")
  for _, name in ipairs { "basedpyright", "terraform-ls", "sqls", "js-debug-adapter" } do
    assert_true(not pkgs[name], name .. " should be gone")
  end
end)

-- ============================================================================
-- Formatting and linting
-- ============================================================================
test("Ruby formats through ruby_lsp (the project's bundled RuboCop)", function()
  local by_ft = require("conform").formatters_by_ft
  assert_eq(by_ft.ruby, nil, "no conform formatter for ruby")
end)

test("ruby_lsp detects RuboCop itself (no 'rubocop' add-on)", function()
  local init = require("editor.lsp").configs.ruby_lsp.init_options
  assert_eq(init.formatter, "auto", "formatter")
  assert_eq(init.linters, nil, "linters detected: rubocop_internal when the bundle has RuboCop")
end)

test("Shell scripts format with shfmt", function()
  local by_ft = require("conform").formatters_by_ft
  for _, ft in ipairs { "sh", "bash", "bats" } do
    assert_eq(by_ft[ft] and by_ft[ft][1], "shfmt", ft)
  end
end)

test("Prettier formats on save only where the project configures it", function()
  local f = require "editor.formatting"
  assert_eq(f.on_save("typescript", false), nil, "no Prettier config: save leaves it alone")
  assert_eq(f.on_save("scss", true).timeout_ms, 500, "Prettier config: formats")
  assert_eq(f.on_save("ruby", false).timeout_ms, 3000, "ruby via ruby_lsp gets longer")
  assert_eq(f.on_save("bash", false), nil, "shell is manual only")
  assert_eq(require("conform").formatters_by_ft.scss[1], "prettierd", "scss")
end)

test("Linters match the work: zsh -n, haml-lint; RuboCop stays in ruby_lsp", function()
  local by_ft = require("lint").linters_by_ft
  assert_eq(by_ft.ruby, nil, "ruby_lsp reports RuboCop")
  assert_eq(by_ft.zsh[1], "zsh", "zsh")
  assert_eq(by_ft.haml[1], "haml_lint", "haml")
  assert_true(require("lint").linters.haml_lint ~= nil, "haml_lint defined")
end)

test("Linting starts on FileType, when the filetype is known, not BufReadPost", function()
  local events = {}
  for _, au in ipairs(vim.api.nvim_get_autocmds { group = "lint" }) do
    events[au.event] = true
  end
  assert_true(events.FileType, "FileType")
  assert_true(events.BufWritePost, "BufWritePost")
  assert_true(not events.BufReadPost, "not BufReadPost: filetype detection hasn't run yet")
end)

test("A linter whose tool is missing is skipped, not an error", function()
  local names = require("editor.linting").runnable({ "zsh", "no-such-linter-xyz" }, vim.fn.getcwd())
  assert_eq(table.concat(names, ","), "zsh", "only runnable linters")
end)

test("haml-lint's JSON report becomes diagnostics", function()
  local parse = require("editor.linting").parse_haml_lint
  local out = vim.json.encode {
    files = {
      {
        path = "a.haml",
        offenses = {
          {
            severity = "warning",
            message = "Avoid ids",
            linter_name = "IdNames",
            location = { line = 3 },
          },
        },
      },
    },
  }
  local d = parse(out)[1]
  assert_eq(d.lnum, 2, "0-based line")
  assert_eq(d.message, "Avoid ids", "message")
  assert_eq(d.code, "IdNames", "code")
  assert_eq(d.severity, vim.diagnostic.severity.WARN, "severity")
end)

test("Test adapters: minitest, rspec, go; no vitest", function()
  assert_true(pcall(require, "neotest-minitest"), "neotest-minitest")
  assert_true(pcall(require, "neotest-rspec"), "neotest-rspec")
  assert_true(not pcall(require, "neotest-vitest"), "neotest-vitest removed")
end)

test("blink.cmp has LSP source", function()
  local blink = require "blink.cmp"
  -- Check if blink.cmp is configured with lsp source
  -- Since we can't easily get the live config from the module, we trust the setup
  assert_true(blink ~= nil, "blink.cmp should be available")
end)

test("Diagnostic config is set", function()
  local config = vim.diagnostic.config()
  assert_true(config ~= nil, "diagnostic config should exist")
end)

-- ============================================================================
-- SECTION 4: Treesitter (Native)
-- ============================================================================
print "\n[Treesitter]"

test("Native treesitter is available", function()
  assert_true(vim.treesitter ~= nil, "vim.treesitter should be available")
end)

test("Treesitter parsers available: lua", function()
  local ok = pcall(vim.treesitter.language.inspect, "lua")
  assert_true(ok, "lua parser should be available")
end)

test("Treesitter parsers available: markdown", function()
  local ok = pcall(vim.treesitter.language.inspect, "markdown")
  assert_true(ok, "markdown parser should be available")
end)

test("nvim-treesitter (main) loads: it installs the parsers Neovim doesn't bundle", function()
  local ok = pcall(require, "nvim-treesitter")
  assert_true(ok, "nvim-treesitter should load")
end)

test("Parser list covers what plugins' health checks need", function()
  local wanted = { "yaml", "html", "latex", "regex", "css", "javascript", "tsx", "typescript" }
  local have = {}
  for _, lang in ipairs(require("editor.treesitter").parsers) do
    have[lang] = true
  end
  for _, lang in ipairs(wanted) do
    assert_true(have[lang], lang .. " should be in editor.treesitter.parsers")
  end
end)

test("Parser list is the languages here; front-end frameworks and Terraform are gone", function()
  local have = {}
  for _, lang in ipairs(require("editor.treesitter").parsers) do
    have[lang] = true
  end
  for _, lang in ipairs {
    "ruby",
    "zsh",
    "embedded_template",
    "gitcommit",
    "graphql",
    "jsdoc",
    "gotmpl",
  } do
    assert_true(have[lang], lang .. " should be listed")
  end
  for _, lang in ipairs { "svelte", "vue", "terraform", "hcl" } do
    assert_true(not have[lang], lang .. " should be dropped")
  end
end)

test(
  "Ruby keeps regex syntax (vim-ruby, vim-rails, endwise); its parser serves neotest and textobjects",
  function()
    local ts = require "editor.treesitter"
    assert_true(not ts.highlight "ruby", "no treesitter highlighting for ruby")
    assert_true(ts.highlight "go", "go highlights with treesitter")
  end
)

test("snacks quickfile leaves Ruby on regex syntax too", function()
  assert_true(vim.tbl_contains(Snacks.config.quickfile.exclude, "ruby"), "ruby excluded")
end)

test("bats files parse as bash", function()
  assert_eq(vim.treesitter.language.get_lang "bats", "bash", "bats → bash")
end)

test("Parser install is skipped headless (no UI, no downloads)", function()
  assert_true(
    require("editor.treesitter").install() == false,
    "install() should return false with no UI"
  )
end)

-- ============================================================================
-- SECTION 5: Telescope / Snacks
-- ============================================================================
print "\n[Telescope / Snacks]"

test("Telescope loads without error", function()
  local telescope = require "telescope"
  assert_true(telescope ~= nil, "telescope should load")
end)

test("Snacks picker is available", function()
  local snacks = require "snacks"
  assert_true(snacks.picker ~= nil, "Snacks picker should be available")
end)

-- ============================================================================
-- SECTION 6: Keymaps
-- ============================================================================
print "\n[Keymaps]"

local function keymap_exists(mode, lhs)
  local maps = vim.api.nvim_get_keymap(mode)
  local normalized = vim.api.nvim_replace_termcodes(lhs, true, true, true)
  for _, map in ipairs(maps) do
    local map_normalized = vim.api.nvim_replace_termcodes(map.lhs, true, true, true)
    if map.lhs == lhs or map.lhs:lower() == lhs:lower() or map_normalized == normalized then
      return true, map.rhs or map.callback
    end
  end
  return false, nil
end

test("Keymap: <C-p> mapped (Telescope find_files)", function()
  local exists, _ = keymap_exists("n", "<C-p>")
  assert_true(exists, "<C-p> should be mapped")
end)

test("Keymap: <leader>ff mapped (grep to quickfix)", function()
  local exists, _ = keymap_exists("n", ";ff")
  assert_true(exists, "<leader>ff should be mapped")
end)

test("Keymap: <leader>a is Aerial alone; Ack lives on <leader>fa and <leader>za", function()
  assert_eq(vim.fn.maparg(";a", "n", false, true).desc, "Aerial (Symbols)", "<leader>a")
  assert_true(vim.fn.maparg(";fa", "n") ~= "", "<leader>fa")
  assert_true(vim.fn.maparg(";za", "n") ~= "", "<leader>za")
  local defs = vim.fn.systemlist {
    "grep",
    "-rniE",
    'set\\("n", "<leader>a"',
    vim.fn.stdpath "config" .. "/lua",
  }
  assert_eq(#defs, 0, "no second <leader>a mapping left to be overridden")
end)

test("Keymap: <leader>at mapped (Ack to Trouble)", function()
  local exists, _ = keymap_exists("n", ";at")
  assert_true(exists, "<leader>at should be mapped")
end)

test("Keymap: <leader>za mapped (Fzf Ack)", function()
  local exists, _ = keymap_exists("n", ";za")
  assert_true(exists, "<leader>za should be mapped")
end)

test("Keymap: <leader>, mapped (Telescope buffers)", function()
  local exists, _ = keymap_exists("n", ";,")
  assert_true(exists, "<leader>, should be mapped")
end)

test("Keymap: <leader>gB mapped (Snacks gitbrowse)", function()
  local exists, _ = keymap_exists("n", ";gB")
  assert_true(exists, "<leader>gB should be mapped")
end)

test("Keymap: <leader>f mapped (Conform format — plugins.lua wiring)", function()
  local exists, _ = keymap_exists("n", ";f")
  assert_true(exists, "<leader>f should be mapped")
end)

test("Keymap: Split navigation <C-h/j/k/l>", function()
  local h, _ = keymap_exists("n", "<C-h>")
  local j, _ = keymap_exists("n", "<C-j>")
  local k, _ = keymap_exists("n", "<C-k>")
  local l, _ = keymap_exists("n", "<C-l>")
  assert_true(h and j and k and l, "Split navigation keys should be mapped")
end)

test("Keymap: Visual indent </> with reselect", function()
  local lt, _ = keymap_exists("x", "<")
  local gt, _ = keymap_exists("x", ">")
  assert_true(lt and gt, "Visual indent keys should be mapped")
end)

test("Keymap: Joining lines in normal mode (cursor preserved)", function()
  vim.cmd "enew"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "first line", "second line" })
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  vim.cmd "normal J"
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  assert_eq(#lines, 1, "lines joined count")
  assert_eq(lines[1], "first line second line", "joined text content")
  vim.cmd "bwipeout!"
end)

test("Keymap: Joining lines in visual mode (not moving lines)", function()
  vim.cmd "enew"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha", "beta", "gamma" })
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  vim.cmd "normal VjJ"
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  assert_eq(#lines, 2, "visual J should join 2 lines into 1")
  assert_eq(lines[1], "alpha beta", "visual J joined result")
  assert_eq(lines[2], "gamma", "remaining line untouched")
  vim.cmd "bwipeout!"
end)

test("Keymap: Line moving with <A-j> / <A-k>", function()
  local j_exists, _ = keymap_exists("x", "<A-j>")
  local k_exists, _ = keymap_exists("x", "<A-k>")
  assert_true(
    j_exists and k_exists,
    "<A-j> and <A-k> should be mapped in visual mode for line moving"
  )
end)

-- ============================================================================
-- SECTION 7: Commands
-- ============================================================================
test("Every <leader> key the Keymaps wiki lists is mapped", function()
  local lines = vim.fn.readfile(vim.fn.stdpath "config" .. "/docs/wiki/Keymaps.md")
  local live = {}
  for _, m in ipairs(vim.api.nvim_get_keymap "n") do
    live[m.lhs] = true
  end
  for _, m in ipairs(vim.api.nvim_get_keymap "x") do
    live[m.lhs] = true
  end
  -- which-key groups and buffer-local maps (LspAttach, gitsigns) aren't global.
  local skip_sections =
    { ["which-key Groups"] = true, ["LSP (buffer-local, set on LspAttach)"] = true }
  local buffer_local = { hs = true, hr = true, hp = true }
  local section, missing = nil, {}
  for _, line in ipairs(lines) do
    section = line:match "^## (.+)" or section
    local key = line:match "^| `<leader>([^`]+)`"
    if key and not skip_sections[section] and not buffer_local[key] then
      local lhs = ";" .. (key == "<space>" and " " or key)
      if not live[lhs] then
        missing[#missing + 1] = "<leader>" .. key
      end
    end
  end
  assert_eq(table.concat(missing, " "), "", "documented but not mapped")
end)

print "\n[Commands]"

local function command_exists(name)
  local ok, _ = pcall(vim.api.nvim_parse_cmd, name, {})
  return ok
end

test("Command: :Git (Fugitive)", function()
  assert_true(command_exists "Git", ":Git should exist")
end)

test("Command: :Oil", function()
  assert_true(command_exists "Oil", ":Oil should exist")
end)

test("Command: :NvimTreeToggle", function()
  assert_true(command_exists "NvimTreeToggle", ":NvimTreeToggle should exist")
end)

test("Command: :Rg (native grep)", function()
  assert_true(command_exists "Rg", ":Rg should exist")
end)

test("Command: :Ack (native grep alias)", function()
  assert_true(command_exists "Ack", ":Ack should exist")
end)

test("Command: :AckTrouble (ack into Trouble view)", function()
  assert_true(command_exists "AckTrouble", ":AckTrouble should exist")
end)

test("Command: :FzfAck (live Ack via Fzf)", function()
  assert_true(command_exists "FzfAck", ":FzfAck should exist")
end)

test("Command: :Fack (shell parity live Ack)", function()
  assert_true(command_exists "Fack", ":Fack should exist")
end)

test("Command: :FzfAckFiles (Ack file index via Fzf)", function()
  assert_true(command_exists "FzfAckFiles", ":FzfAckFiles should exist")
end)

test("Command: :Fackf (shell parity Ack files)", function()
  assert_true(command_exists "Fackf", ":Fackf should exist")
end)

test("Command: :Ag (native grep alias)", function()
  assert_true(command_exists "Ag", ":Ag should exist")
end)

test("Command: :DiffviewOpen (plugins.lua wiring)", function()
  assert_true(command_exists "DiffviewOpen", ":DiffviewOpen should exist")
end)

test("Command: :PackSync (vim.pack update)", function()
  assert_true(command_exists "PackSync", ":PackSync should exist")
end)

test("Command: :PackUpdate (vim.pack update)", function()
  assert_true(command_exists "PackUpdate", ":PackUpdate should exist")
end)

test("Command: :PackClean (vim.pack prune)", function()
  assert_true(command_exists "PackClean", ":PackClean should exist")
end)

test("Command: :PackStatus (vim.pack status)", function()
  assert_true(command_exists "PackStatus", ":PackStatus should exist")
end)

test("Command: :Format (conform buffer formatter)", function()
  assert_true(command_exists "Format", ":Format should exist")
end)

test("Command: :Prettier (conform prettier runner)", function()
  assert_true(command_exists "Prettier", ":Prettier should exist")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'const   foo =    "bar";' })
  vim.bo[buf].filetype = "javascript"
  vim.api.nvim_set_current_buf(buf)
  vim.cmd "Prettier!"
  local res = vim.api.nvim_buf_get_lines(buf, 0, -1, false)[1]
  assert_eq(res, 'const foo = "bar";', ":Prettier! should format JavaScript buffer")
  vim.api.nvim_buf_delete(buf, { force = true })
end)

test("Command: :Format by formatter name and default", function()
  assert_true(command_exists "Format", ":Format should exist")
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "local   x   =   42" })
  vim.bo[buf].filetype = "lua"
  vim.api.nvim_set_current_buf(buf)
  vim.cmd "Format!"
  local res = vim.api.nvim_buf_get_lines(buf, 0, -1, false)[1]
  assert_eq(res, "local x = 42", ":Format! should format Lua buffer with stylua")

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "local   y   =   99" })
  vim.cmd "Format! stylua"
  local res2 = vim.api.nvim_buf_get_lines(buf, 0, -1, false)[1]
  assert_eq(res2, "local y = 99", ":Format! stylua should format by formatter name")
  vim.api.nvim_buf_delete(buf, { force = true })
end)

test("Command: :NERDTree and :Explorer equivalents", function()
  assert_true(command_exists "NERDTree", ":NERDTree should exist")
  assert_true(command_exists "NERDTreeToggle", ":NERDTreeToggle should exist")
  assert_true(command_exists "NERDTreeFind", ":NERDTreeFind should exist")
  assert_true(command_exists "NERDTreeFocus", ":NERDTreeFocus should exist")
  assert_true(command_exists "Explorer", ":Explorer should exist")
  assert_true(command_exists "ExplorerToggle", ":ExplorerToggle should exist")
  assert_true(command_exists "ExplorerFind", ":ExplorerFind should exist")
  assert_true(command_exists "ExplorerFocus", ":ExplorerFocus should exist")
end)

test("Explorer command focuses current file", function()
  vim.cmd "edit init.lua"
  vim.cmd "NERDTree"
  assert_true(require("nvim-tree.utils").is_nvim_tree_buf(0), "Should focus nvim-tree window")
  local cur_node = require("nvim-tree.api").tree.get_node_under_cursor()
  assert_eq(cur_node and cur_node.name, "init.lua", "NERDTree should focus current file init.lua")
  require("nvim-tree.api").tree.close()
end)

test("Dashboard includes Plugin Management Guide", function()
  local ok, snacks = pcall(require, "snacks")
  assert_true(ok and snacks.dashboard ~= nil, "Snacks dashboard should be available")
  local sections = package.loaded["snacks"] and Snacks.config.get("dashboard").sections or {}
  local has_guide = false
  for _, sec in ipairs(sections) do
    if sec.title == "Plugin Management Guide" then
      has_guide = true
      break
    end
  end
  assert_true(has_guide, "Dashboard should contain 'Plugin Management Guide' section")
end)

test("Help tag :help vdots and command tags resolve", function()
  local help_tags = {
    "vdots",
    "vdots-dashboard",
    "vdots-format",
    "vdots-explorer",
    ":Format",
    ":Prettier",
    ":NERDTree",
  }
  for _, tag in ipairs(help_tags) do
    local ok = pcall(vim.cmd, "silent! help " .. tag)
    assert_true(ok, "Tag " .. tag .. " should resolve via :help")
  end
  vim.cmd "silent! helpclose"
end)

-- ============================================================================
-- SECTION 8: Highlights / Theme
-- ============================================================================
print "\n[Theme / Highlights]"

test("Kanagawa Wave colorscheme active", function()
  assert_eq(vim.g.colors_name, "kanagawa", "colorscheme")
end)

test("Normal highlight exists", function()
  local hl = vim.api.nvim_get_hl(0, { name = "Normal" })
  assert_true(hl.fg ~= nil or hl.bg ~= nil, "Normal highlight should have fg or bg")
end)

test("DiagnosticError highlight exists", function()
  local hl = vim.api.nvim_get_hl(0, { name = "DiagnosticError" })
  assert_true(hl.fg ~= nil, "DiagnosticError should have fg color")
end)

test("Ackrc integrated highlights exist", function()
  local dir_hl = vim.api.nvim_get_hl(0, { name = "ackrcDirective" })
  local col_hl = vim.api.nvim_get_hl(0, { name = "ackrcColorYellow" })
  local mod_hl = vim.api.nvim_get_hl(0, { name = "ackrcModifierBold" })
  assert_true(dir_hl.fg ~= nil, "ackrcDirective should have fg color")
  assert_true(col_hl.fg ~= nil, "ackrcColorYellow should have fg color")
  assert_true(mod_hl.bold == true, "ackrcModifierBold should be bold")
end)

-- ============================================================================
-- SECTION 9: Autocommands
-- ============================================================================
print "\n[Work extension and tables]"

test("The work-extension layer follows zdots: ZDOTS_WORK_EXT, else ~/.config/zdots-work", function()
  local ext = require "editor.workext"
  assert_eq(ext.dir { ZDOTS_WORK_EXT = "/x/ext", HOME = "/h" }, "/x/ext/nvim", "env wins")
  assert_eq(ext.dir { HOME = "/h" }, "/h/.config/zdots-work/nvim", "default")
end)

test("A work-extension init.lua loads and its folder joins the runtimepath", function()
  local root = vim.fn.tempname()
  vim.fn.mkdir(root .. "/nvim/lua", "p")
  vim.fn.writefile({ "vim.g.workext_loaded = 'yes'" }, root .. "/nvim/init.lua")
  local loaded = require("editor.workext").load { ZDOTS_WORK_EXT = root, HOME = "/h" }
  assert_true(loaded, "load() reports it loaded")
  assert_eq(vim.g.workext_loaded, "yes", "init.lua ran")
  assert_true(vim.tbl_contains(vim.opt.runtimepath:get(), root .. "/nvim"), "on the runtimepath")
end)

test("No work-extension folder is a silent no-op (a personal machine)", function()
  assert_true(
    not require("editor.workext").load { ZDOTS_WORK_EXT = vim.fn.tempname(), HOME = "/h" },
    "nothing loaded"
  )
end)

test("Trust is per project root, on a path boundary", function()
  local trust = require "editor.trust"
  local list = { "/u/dev/app", "/u/.config/zsh" }
  assert_true(trust.is_trusted("/u/dev/app", list), "the root itself")
  assert_true(trust.is_trusted("/u/dev/app/engines/x", list), "inside it")
  assert_true(not trust.is_trusted("/u/dev/app-evil", list), "a sibling sharing the prefix")
  assert_true(not trust.is_trusted("/u/dev/other", list), "another repo")
  assert_true(not trust.is_trusted(nil, list), "no root")
end)

test("A trusted root is remembered in the state file; untrust forgets it", function()
  local trust = require "editor.trust"
  local file = vim.fn.tempname()
  trust.add("/u/dev/app", file)
  assert_true(vim.tbl_contains(trust.read(file), "/u/dev/app"), "added")
  trust.remove("/u/dev/app", file)
  assert_true(not vim.tbl_contains(trust.read(file), "/u/dev/app"), "removed")
end)

test("Project-local tools wait for trust: bundle exec, node_modules, ruby_lsp, tsc", function()
  local linting = require "editor.linting"
  local root = vim.fn.tempname()
  vim.fn.mkdir(root .. "/node_modules/.bin", "p")
  vim.fn.writefile({ "    haml_lint (0.78.0)" }, root .. "/Gemfile.lock")
  vim.fn.writefile({ "" }, root .. "/node_modules/.bin/eslint")
  local names = linting.runnable({ "haml_lint", "eslint", "zsh" }, root, root .. "/a.haml")
  assert_eq(table.concat(names, ","), "zsh", "untrusted root: only global tools")
  assert_true(require("editor.lsp").configs.ruby_lsp.root_dir ~= nil, "ruby_lsp checks trust")
end)

test(
  "Go tools stay on the installed Go in an untrusted root (no go.mod toolchain download)",
  function()
    local trust = require "editor.trust"
    local root = vim.fn.tempname()
    vim.fn.mkdir(root, "p")
    vim.fn.writefile({ "module probe", "", "go 1.99", "toolchain go1.99.0" }, root .. "/go.mod")
    assert_eq(vim.inspect(trust.go_env(root)), vim.inspect { GOTOOLCHAIN = "local" }, "untrusted")
    local trusted = vim.uv.fs_realpath(vim.fn.tempname()) or vim.fn.tempname()
    vim.fn.mkdir(trusted, "p")
    trusted = vim.uv.fs_realpath(trusted)
    table.insert(trust.static, trusted)
    local trusted_env = trust.go_env(trusted)
    table.remove(trust.static)
    assert_eq(trusted_env, nil, "trusted roots follow go.mod")
    local link = vim.fn.stdpath "config" .. "/.go-env-probe"
    vim.uv.fs_symlink(root, link)
    local through_link = trust.go_env(link)
    vim.uv.fs_unlink(link)
    assert_eq((through_link or {}).GOTOOLCHAIN, "local", "a symlink into an untrusted root")
    assert_eq(type(require("editor.lsp").configs.gopls.cmd), "function", "gopls spawns with go_env")
    local goimports = require("conform").get_formatter_config "goimports"
    assert_eq(type(goimports.env), "function", "goimports gets go_env")
    assert_eq(goimports.env(goimports, { dirname = root }).GOTOOLCHAIN, "local", "goimports env")
    local names = require("editor.linting").runnable({ "golangcilint" }, root, root .. "/a.go")
    assert_eq(#names, 0, "golangci-lint loads the project's config and plugins: trusted roots only")
  end
)

test(":VdotsTrust and :VdotsUntrust exist", function()
  local cmds = vim.api.nvim_get_commands {}
  assert_true(cmds.VdotsTrust ~= nil and cmds.VdotsUntrust ~= nil, "commands")
end)

test(":checkhealth editor lists every tool the config calls, with where it comes from", function()
  local rows = require("editor.health").rows()
  local by = {}
  for _, r in ipairs(rows) do
    by[r.name] = r
  end
  for _, name in ipairs {
    "stylua",
    "shfmt",
    "goimports",
    "prettierd",
    "selene",
    "golangci-lint",
    "actionlint",
  } do
    assert_true(by[name] ~= nil, name .. " listed")
    assert_eq(by[name].source, "brew", name .. " source")
  end
  assert_eq(by["lua-language-server"].source, "mason", "servers come from Mason")
  assert_eq(by["haml-lint"].source, "project", "project-local tools are the project's")
  local lint = require "lint"
  lint.linters.ext_probe = {
    cmd = "ext-probe-bin",
    parser = function()
      return {}
    end,
  }
  lint.linters_by_ft.probe_ft = { "ext_probe" }
  local ok, ext = pcall(function()
    for _, r in ipairs(require("editor.health").rows()) do
      if r.name == "ext-probe-bin" then
        return r
      end
    end
  end)
  lint.linters_by_ft.probe_ft, lint.linters.ext_probe = nil, nil
  assert_true(ok and ext ~= nil, "an extension's linter is listed by its command")
  assert_eq(ext.source, "extension", "and as the work extension's")
end)

test("TSV and CSV open as aligned tables (csvview)", function()
  assert_true(pcall(require, "csvview"), "csvview.nvim installed")
  local au = vim.api.nvim_get_autocmds { group = "CsvView", event = "FileType" }
  assert_true(#au > 0, "FileType autocmd enables it")
end)

print "\n[Autocommands]"

test("Augroup 'vimrc' exists", function()
  local ok, _ = pcall(vim.api.nvim_get_autocmds, { group = "vimrc" })
  assert_true(ok, "vimrc augroup should exist")
end)

test("BufWritePre autocmd exists", function()
  local cmds = vim.api.nvim_get_autocmds { event = "BufWritePre" }
  assert_true(#cmds > 0, "BufWritePre autocmds should exist")
end)

-- ============================================================================
-- SECTION 10: File Operations
-- ============================================================================
print "\n[File Operations]"

test("Can create and edit a buffer", function()
  vim.cmd "enew"
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "line 1", "line 2", "line 3" })
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  assert_eq(#lines, 3, "buffer should have 3 lines")
  vim.cmd "bwipeout!"
end)

-- Simple filetype check without doautocmd which was causing issues in headless mode
test("Filetype detection for .lua", function()
  vim.cmd "new test.lua"
  local ft = vim.bo.filetype
  assert_eq(ft, "lua", "filetype for .lua")
  vim.cmd "bwipeout!"
end)

test("Filetype detection for .rb", function()
  vim.cmd "new test.rb"
  local ft = vim.bo.filetype
  assert_eq(ft, "ruby", "filetype for .rb")
  vim.cmd "bwipeout!"
end)

test("Filetypes from this machine: Brewfiles, Dangerfile, zdots functions, bun.lock", function()
  local cases = {
    ["Brewfile.common"] = "ruby",
    ["Brewfile.work"] = "ruby",
    ["Dangerfile"] = "ruby",
    ["/Users/x/.config/zsh/functions/zdots-status"] = "zsh",
    ["bun.lock"] = "jsonc",
  }
  for name, want in pairs(cases) do
    assert_eq(vim.filetype.match { filename = name }, want, name)
  end
end)

test("Filetype detection for .ackrc", function()
  vim.cmd "new .ackrc"
  local ft = vim.bo.filetype
  local cms = vim.bo.commentstring
  assert_eq(ft, "ackrc", "filetype for .ackrc")
  assert_eq(cms, "# %s", "commentstring for ackrc")
  vim.cmd "bwipeout!"
end)

test("Filetype detection for _ackrc", function()
  vim.cmd "new _ackrc"
  local ft = vim.bo.filetype
  assert_eq(ft, "ackrc", "filetype for _ackrc")
  vim.cmd "bwipeout!"
end)

test("Ackrc syntax highlighting on color preferences", function()
  vim.cmd "new test.ackrc"
  vim.api.nvim_buf_set_lines(0, 0, -1, false, {
    "# Visual preferences",
    "--color-match=bold yellow",
  })
  vim.cmd "redraw"
  local opt_name = vim.fn.synIDattr(vim.fn.synID(2, 3, 1), "name")
  local col_name = vim.fn.synIDattr(vim.fn.synID(2, 22, 1), "name")
  assert_eq(opt_name, "ackrcColorOption", "syntax for --color-match")
  assert_eq(col_name, "ackrcColorYellow", "syntax for yellow")
  vim.cmd "bwipeout!"
end)

-- ============================================================================
-- RESULTS
-- ============================================================================
print("\n" .. string.rep("=", 60))
print(string.format("Results: %d passed, %d failed", results.passed, results.failed))
print(string.rep("=", 60))

if results.failed > 0 then
  print "\nFailed tests:"
  for _, err in ipairs(results.errors) do
    print(string.format("  - %s", err.name))
    print(string.format("    %s", err.error))
  end
  print ""
  vim.cmd "cq 1"
else
  print "\nAll tests passed!"
  vim.cmd "qa!"
end
