# LSP and Tooling

The tooling follows the work I do: a Rails app (Minitest, HAML, JavaScript
with Flow, SCSS, Buildkite YAML), TypeScript 7 on bun, zdots (zsh, bash, bats,
Ruby with RSpec), Go, and Markdown everywhere. Tooling for other stacks is gone.

Servers are set in `lua/editor/lsp.lua` with `vim.lsp.config()` and enabled
with `vim.lsp.enable()`. Completion is blink.cmp. conform.nvim formats
(`lua/editor/formatting.lua`); nvim-lint lints (`lua/editor/linting.lua`) on
`FileType` (when a file opens) and `BufWritePost`.

## Tool Sources: One per Tool

| Source | Owns | Why |
|---|---|---|
| **Mason** (`lua/editor/mason.lua`) | `lua-language-server`, `gopls`, `yaml-language-server`, `bash-language-server`, `marksman`, `vtsls` | used *only* inside Neovim |
| **zdots Brewfile** (`Brewfile.common`) | `stylua`, `selene`, `luacheck`, `shellcheck`, `shfmt`, `prettier`, `prettierd`, `goimports`, `golangci-lint`, `delve`, `actionlint` | the shell and CI run these too |
| **The project** (bundle, `node_modules`) | `ruby-lsp` and the pinned RuboCop, `haml-lint`, TypeScript 7's `tsc --lsp`, `eslint` and `stylelint` | project-pinned versions |

Don't add a lint or format tool to Mason, and don't add an LSP server to the
Brewfile. `require("editor.mason").setup()` runs before `vim.lsp.enable()` and
prepends `mason/bin` to PATH. It is **skipped entirely under `$CI` and
headless**, so it never downloads on a throwaway runner. A new machine needs one
Neovim restart for the servers to attach.

## Checking the Toolchain

`:checkhealth editor` lists every tool the config calls, grouped by where it
comes from (Brewfile, Go, Mason, the project, the work extension), and warns
on one that's missing. It reads the lists from `editor.formatting`,
`editor.linting` and `editor.mason`, so it can't drift from what runs.

## Trusted Projects

Opening a file must not run a cloned repo's code. Tools that load code from the
project wait until its root is trusted: `bundle exec` linters (haml-lint),
`node_modules/.bin` linters (eslint, stylelint), ruby-lsp (it builds a bundle
from the project's Gemfile), `tsc --lsp`, vtsls's workspace TypeScript, and
golangci-lint (it loads the project's config and plugins). Global tools
(zsh -n, selene, actionlint) run anywhere.

A go.mod `toolchain` line makes the go command download that Go and run it.
In an untrusted root, gopls and goimports run with `GOTOOLCHAIN=local`
(`require("editor.trust").go_env`), so they stay on the installed Go.

Trusted: this config, the zdots repo, roots added with `:VdotsTrust [dir]`
(kept in `stdpath("state")/vdots/trusted-roots`; `:VdotsUntrust` removes one),
and roots the work-extension layer adds with `require("editor.trust").allow()`.
Trust covers a root and everything under it, on a path boundary.

## Language Servers

| Server | Where | Notes |
|--------|-------|-------|
| `ruby_lsp` | Ruby | `formatter = "auto"`, linters detected: the bundle's RuboCop formats and reports through ruby-lsp's own integration (`rubocop_internal`). Naming `"rubocop"` would load RuboCop's add-on, which crashes after the first edit with RuboCop 1.82. |
| `vtsls` | JavaScript, TypeScript before 7 | Navigation and completion. Where a `.flowconfig` exists, `javascript.validate.enable = false`, so Flow annotations aren't flagged. Skips TypeScript 7 roots |
| `tsc` | TypeScript 7 | TypeScript 7's own server (`node_modules/.bin/tsc --lsp --stdio`). Attaches only where `node_modules/typescript` is 7 or later (`editor.lsp.native_ts`) |
| `bashls` | zdots | `sh`, `bash` and `bats`; runs shellcheck with `--external-sources` |
| `gopls` | Go | `staticcheck`, `unusedparams`, `shadow`, `nilness`, `unusedwrite`; inlay hints |
| `yamlls` | YAML | SchemaStore on; Buildkite's schema for `.buildkite/*.yml` |
| `marksman` | Markdown | links and headings |
| `lua_ls` | Lua | `globals = {"vim"}`, `checkThirdParty = false` |

zsh has no server: bash-language-server and shellcheck don't speak zsh.
`zsh -n` lints it instead.

## Completion

**blink.cmp** (`saghen/blink.cmp`, vim.pack with a `1.*` version range for the prebuilt fuzzy lib) with sources: `lsp`, `path`, `snippets`, `buffer`. blink registers its LSP capabilities automatically.

`completeopt` is set to `menuone,noselect,noinsert`; `omnifunc` falls back to `vim.lsp.omnifunc` for manual `<C-x><C-o>`.

## Embedded Language LSP

**otter.nvim** provides LSP support inside embedded code blocks (e.g., Ruby inside ERB `<% %>` tags). Configured in `lua/plugins.lua`.

## LSP Keymaps (buffer-local, set on LspAttach)

| Key | Action |
|-----|--------|
| `gd` | Definition |
| `K` | Hover |
| `gr` | References |
| `gI` | Go to implementation |
| `gy` | Go to type definition |
| `<leader>rn` | Rename symbol |
| `<leader>ca` | Code action |
| `[d` / `]d` | Previous / next diagnostic |
| `<leader>cd` | Diagnostic float (current line) |
| `<leader>ih` | Toggle inlay hints (any LSP supporting `textDocument/inlayHint`: vtsls, gopls, ruby_lsp …) |

## Formatters (conform.nvim)

| Filetype | Formatter | On save |
|----------|-----------|---------|
| Lua | `stylua` | yes |
| Ruby | ruby_lsp (the bundle's RuboCop) | yes, 3000 ms |
| Go | `goimports`, then `gofmt` | yes |
| JS, TS, JSX, TSX, JSON, JSONC, YAML, CSS, SCSS, GraphQL | `prettierd`, else `prettier` | only where the project has a Prettier config |
| sh, bash, bats | `shfmt` (reads `.editorconfig`) | no: zdots isn't shfmt-clean yet |

Others get the LSP's formatter as a fallback. The save timeout is 500 ms.

- `<leader>f` (normal or visual) runs `conform.format()`.
- `:Format [formatter]` runs the default or a named formatter, with completion. `:Format!` runs it synchronously.
- `:Prettier` (and `:Prettier!`) runs `prettierd`/`prettier` on any buffer.
- `:FormatToggle` turns format on save off and on; `:FormatToggle!` does it for the buffer only.
- `:ConformInfo` shows the active formatters.

## Linters (nvim-lint)

A linter runs only when its tool is there for the buffer's project
(`editor.linting.runnable`). A missing tool is skipped, never an error.

| Filetype | Linter | Runs when |
|----------|--------|-----------|
| Lua | `selene` | the project has `selene.toml` |
| zsh | `zsh -n` | always |
| HAML | `haml-lint` (`bundle exec`, JSON reporter) | the bundle has `haml_lint` |
| Go | `golangci-lint` | it's installed and the root is trusted |
| JS, JSX | `eslint` | `node_modules/.bin/eslint` exists |
| CSS, SCSS | `stylelint` | `node_modules/.bin/stylelint` exists |
| YAML | `actionlint` | the file is under `.github/workflows/` |

RuboCop is reported by ruby_lsp and shellcheck by bashls, so neither runs twice.

## Tests (neotest)

| Adapter | Project | Runs |
|---------|---------|------|
| `neotest-minitest` | Rails apps | `bundle exec ruby -Itest <file>` |
| `neotest-rspec` | zdots, gems | `bundle exec rspec` |
| `neotest-go` | Go | `go test -v -race`, table tests |

The adapters read test files with treesitter, so the Ruby parser is installed.
Ruby still highlights with its regex syntax (see Plugins, Treesitter).

## Debugging (DAP)

| Language | Adapter |
|----------|---------|
| Go | `nvim-dap-go` (delve, from the Brewfile) |
| Ruby | `nvim-dap-ruby` (`rdbg` from the bundle) |

## CLI Tooling

Formatters, linters, and DAP adapters (`stylua`, `selene`, `goimports`, `golangci-lint`, `delve`, …) come from the zdots Brewfile or mise and resolve from PATH — Neovim (nvim-lint, conform) invokes them but does not manage them. `test/lint.sh` runs `luacheck` + `stylua --check` + `selene` (config: `selene.toml` + `vim.yml` std lib) and is what CI (`.github/workflows/lint.yml`) and `.pre-commit-config.yaml` enforce.

## vdots CLI tooling

The `bin/vdots-*` scripts (shim, read-aloud, doctor, update) are on PATH via the zdots shell (`~/.config/zsh/.zshrc.local`, interim — zdots Z-337 tracks native pickup). That file also wires `man/` onto `MANPATH` and registers `completions/_vdots`. See [Read-Aloud](Read-Aloud.md) for the read-aloud toolchain.

## Runtime Providers

Configured in `lua/editor/options.lua`:

- **Ruby**: `neovim-ruby-host` via mise shims; disabled if not found
- **Python**: `python3` via mise shims (requires `pynvim` or `neovim` module); disabled if absent
- **Node**: disabled (`g.loaded_node_provider = 0`)
- **Perl**: disabled

PATH inside Neovim prepends `~/.local/share/mise/shims` and `/opt/homebrew/opt/openjdk/bin`; `JAVA_HOME` is set if the Homebrew OpenJDK directory exists.
