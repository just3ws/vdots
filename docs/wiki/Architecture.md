# Architecture

vdots is a single-repo Lua configuration for Neovim 0.12+. All modules live under `lua/`; the entrypoint is `init.lua`. Plugins are managed by the native `vim.pack` API introduced in Neovim 0.12 — no lazy.nvim or packer at runtime (`nvim-pack-lock.json` is the lockfile).

## Entrypoint

`init.lua` runs in this order:

1. **Leader key** — `;` (all other options live in `lua/editor/options.lua`)
2. **Plugin declarations** — `vim.pack.add({...})` — all plugins declared in one block
3. **Module requires** — `editor.*` (options, keymaps, autocmds, commands, llm, usage, errors, search, healthcheck)
4. **Snacks + theme** — snacks setup, `colorscheme kanagawa` (Lotus in light, Wave in dark), `ui.kanagawa` highlight overrides, lualine, diagnostics, native treesitter
5. **Mason** — `require("editor.mason").setup()` (editor-only LSP servers; skipped headless/CI) — runs before LSP enable so `mason/bin` is on PATH
6. **Plugin setup** — `require("plugins").setup_all()` configures every vim.pack plugin and binds its keymaps
7. **LSP wiring** — `LspAttach` autocmd, then `require("editor.lsp").setup()` (per-server `vim.lsp.config()`, then `vim.lsp.enable()`)
8. **User commands** — `:PackSync`, `:VdotsRead*`, `:VdotsRecentMarkdown`
9. **Work extension** — `require("editor.workext").load()`, last (see zdots Integration)

## Module Layout

```
init.lua                    Entrypoint; plugin declarations + top-level wiring
lua/
  plugins.lua               setup_all(): every plugin's setup() + its keymaps
  filetypes.lua             vim.filetype.add() — custom extensions/filenames/patterns
  editor/
    options.lua             ALL vim.opt + vim.g (init.lua sets only the leader)
    keymaps/init.lua        All non-plugin keymaps (module dir; require "editor.keymaps")
    autocmds.lua            Autocommands: resize, cursor restore, whitespace cleanup, yank mirror
    commands.lua            User commands: :Reload, :Vimrc*, :Zshenv*, :ZdotsIngest, :VdotsRead*
    lsp.lua                 Language servers: configs, TypeScript 7 and Flow root predicates
    formatting.lua          conform: formatters, format on save, :FormatToggle
    linting.lua             nvim-lint: linters, runnable() checks, haml-lint parser
    mason.lua               Editor-only LSP servers via Mason (see LSP-and-Tooling)
    workext.lua             Loads the machine's work-extension layer (zdots-work)
    trust.lua               Which project roots may run their own tools (:VdotsTrust)
    health.lua              :checkhealth editor: every tool the config calls and its source
    mdfiles.lua             Markdown-file predicate for the dashboard Recent Markdown list
    explorer.lua            nvim-tree NERDTree-style mappings
    search.lua              Native rg grep → quickfix (:Rg, <leader>ff)
    telescope.lua           Telescope defaults
    treesitter.lua          Native TS highlighting (vim.treesitter.start), parser install, textobjects
  vdots/
    readaloud/              Markdown read-aloud plugin + publish pipeline
                            (see wiki: Read-Aloud). parse / frontmatter /
                            pronounce / pace / preview / player / mediakeys.
    llm.lua                 Local llama.cpp integration (ai-query)
    usage.lua               Friction telemetry → :NvimUsage
    errors.lua              Error log → :NvimErrors
    healthcheck.lua         Deprecation-warning filter/log
  ui/
    diagnostics.lua         Diagnostic display config
    kanagawa.lua       Kanagawa Wave palette + highlight overrides (colorscheme is "kanagawa-wave")
    lualine.lua             lualine theme (kanagawa Wave colours) + rails_env component
  zdots/
    init.lua                Lua bridge to the zdots shell platform (zdots-ctx, ztask, pi-ctx-*)
after/
  ftplugin/                 Per-filetype overrides: go, javascript, lua, ruby, typescript, vim
  plugin/
    abbreviations.lua       Global iabbrev typo corrections + filetype-scoped snippets
```

## Plugin Manager

`vim.pack` (native, Neovim 0.12). All plugins are declared with `vim.pack.add()` in `init.lua` and configured in `lua/plugins.lua`. The `:PackSync` user command calls `vim.pack.update()`; `nvim-pack-lock.json` is the lockfile.

## zdots Integration (`lua/zdots/`)

`lua/zdots/init.lua` is the Lua bridge to the [zdots](https://github.com/just3ws/zdots/wiki) shell platform. It shells out to `~/.config/zsh/bin/` commands:

| Function | Shell command | Purpose |
|----------|--------------|---------|
| `M.get_status()` | `pi-ctx-status` | Platform status for `:ZdotsStatus` float |
| `M.ztask(subcmd)` | `ztask <subcmd> --json` | Task list as data (no picker or keymap calls it now) |
| `M.hydrate_context(file)` | `pi-ctx-hydrate --file --brief` | Context blob injected into CodeCompanion chat |
| `M.ingest_buffer(bufnr)` | `zdots-ctx capture --file` | Feed current buffer into the Knowledge Layer |

### Work Extension

zdots sources `${ZDOTS_WORK_EXT:-~/.config/zdots-work}/init.zsh` (`conf.d/31-work-ext.zsh`).
vdots mirrors it: `editor.workext` puts `<ext>/nvim` on the runtimepath and runs
`<ext>/nvim/init.lua` after every plugin is set up. Employer wiring (its own
linters, servers or filetypes) lives there, never in this public repo. It can
add to `editor.linting.requires` and `lint.linters_by_ft`. No folder, as on a
personal machine, is a silent no-op.

## Control-plane CLI (`bin/`)

`bin/vdots` is a thin dispatcher — `vdots <noun>` → `bin/vdots-<noun>` or a git
verb — matching `zdots <noun>` / `phx {…}` on the rest of the platform. Each
script is standalone; the shim just routes.

| Script | Role |
|---|---|
| `vdots-doctor` | static health check ("brew doctor"); delegates to `vdots-ctl check --json`, exits 1 on `[FAIL]` |
| `vdots-ctl` | live `nvim --headless +checkhealth`, summarised |
| `vdots-update` | `vim.pack` update + prune + test + lockfile diff |
| `vdots-read` (+ `vdots-read.lua`) | headless read-aloud; `.lua` is the parse/pace/pronounce bridge |
| `vdots-publish` | pre-flight report + `vdots-listen publish` |
| `vdots-listen` (+ `vdots-listen-catalog.py`) | the listen library + article/catalog generator |
| `vdots-readability` | Flesch / grade JSON for prose on stdin |
| `vdots-mediakey-helper.swift` | compiled Now-Playing helper (`vdots doctor --fix`) |
| `vdots-readaloud-swiftbar` | SwiftBar menu-bar remote |

Man pages live in `man/man1/*.1`; the zsh completion in `completions/_vdots`.
The zdots shell (`~/.config/zsh/.zshrc.local`, interim) puts `bin/` on PATH,
`man/` on MANPATH, and registers the completion.
