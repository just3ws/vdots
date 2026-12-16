# Keymaps

Leader key is `;`. In normal mode `;` is also mapped to `:` (enter command mode), so leader sequences must be typed within `timeoutlen`. Pause after `;` for ~300 ms and which-key shows available bindings grouped by prefix.

## which-key Groups

| Prefix | Group |
|--------|-------|
| `<leader>ai` | AI |
| `<leader>b` | buffer |
| `<leader>c` | code |
| `<leader>d` | debug |
| `<leader>e` | explorer |
| `<leader>f` | find / format |
| `<leader>g` | git |
| `<leader>h` | git hunks |
| `<leader>n` | notifications |
| `<leader>P` | plugins |
| `<leader>s` | search |
| `<leader>t` | test |
| `<leader>u` | ui / toggle |
| `<leader>w` | window |
| `<leader>q` | quit |
| `<leader>x` | diagnostics (Trouble) |

## General

| Key | Action |
|-----|--------|
| `;` | Enter command mode (`:`) |
| `<CR>` | Clear search highlight |
| `n` / `N` | Next / prev match (direction-aware) |
| `j` / `k` | Move by visual line (`gj` / `gk`) |
| `;;` | Select current line (`V`) |
| `Q` | Disabled (prevents accidental Ex mode) |
| `<leader>D` | Delete to the black hole register |
| `<leader>qq` | Quit all |

## Splits & Tabs

| Key | Action |
|-----|--------|
| `<C-h/j/k/l>` | Move between splits |
| `<S-h>` | Previous tab |
| `<S-l>` | Next tab |
| `<leader>ww` | Other window |
| `<leader>wd` | Delete window |

## Visual Mode

| Key | Action |
|-----|--------|
| `<` | Indent left, keep selection |
| `>` | Indent right, keep selection |

## Config Shortcuts

| Key | Action |
|-----|--------|
| `<leader>fc` | Find a config file |

`:Reload` re-sources the config and `:Vimrc` edits it (see Commands).

## Navigation

| Key | Action |
|-----|--------|
| `s` | Flash jump (any visible char, normal/visual/op) |
| `S` | Flash treesitter jump |
| `-` | Open parent directory (Oil) |
| `<leader>e` | Toggle nvim-tree sidebar |
| `<leader>ef` | Reveal the current file in the sidebar |
| `<leader>er` | Collapse the tree back to the current file |
| `<leader>a` | Toggle Aerial (code outline) |

## Search & Pickers (Snacks)

| Key | Action |
|-----|--------|
| `<leader><space>` | Smart find files |
| `<leader>,` | Buffer list |
| `<leader>/` | Live grep |
| `<leader>:` | Command history |
| `<leader>n` | Notification history |
| `<leader>un` | Dismiss all notifications |
| `<leader>bd` | Delete buffer (keeps layout) |

## Search (Telescope)

| Key | Action |
|-----|--------|
| `<C-p>` | Find files |
| `<leader>ff` | Fackf: Ack file finder (Fzf, respects `.ackrc`) |
| `<leader>fF` | Live grep |
| `<leader>fb` | Open buffers |
| `<leader>fh` | Help tags |
| `<leader>fg` | Live grep |
| `<leader>fr` | Recent files |

## Search (Ack and Fzf, shell parity)

| Key | Action |
|-----|--------|
| `<leader>fa` / `<leader>za` | Fack: live Ack search |
| `<leader>zf` | Fackf: Ack file finder |
| `<leader>fA` | Ack straight into quickfix |
| `<leader>at` | Ack the workspace into Trouble |
| `<leader>zb` | Fzf: buffers |
| `<leader>zg` | Fzf: live grep |
| `<leader>zh` | Fzf: help tags |
| `<leader>zq` | Fzf: quickfix list |

## Git

| Key | Action |
|-----|--------|
| `<leader>gd` | Diffview open |
| `<leader>gD` | Diffview close |
| `<leader>gh` | File history (Diffview) |
| `<leader>gB` | Git browse (open in GitHub) |
| `]h` / `[h` | Next / prev hunk (Gitsigns) |
| `<leader>hs` | Stage hunk |
| `<leader>hr` | Reset hunk |
| `<leader>hp` | Preview hunk |

## LSP (buffer-local, set on LspAttach)

| Key | Action |
|-----|--------|
| `gd` | Go to definition |
| `gI` | Go to implementation |
| `gy` | Go to type definition |
| `K` | Hover documentation |
| `gr` | References |
| `<leader>rn` | Rename symbol |
| `<leader>ca` | Code action |
| `[d` / `]d` | Previous / next diagnostic |
| `<leader>cd` | Diagnostic float (current line) |
| `<leader>ih` | Toggle inlay hints (any LSP supporting textDocument/inlayHint: vtsls, gopls, ruby_lsp …) |

## Plugin & Package Management (`vim.pack`)

| Key / Command | Action |
|---------------|--------|
| `<leader>L` / `<leader>Pu` | Interactive plugin update review buffer (`:PackUpdate`) |
| `<leader>Ps` | Sync plugins to lockfile (`:PackSync`) |
| `<leader>Pc` | Prune unmanaged/inactive plugins from disk (`:PackClean`) |
| `<leader>PS` | Active plugin status toast (`:PackStatus`) |
| `./bin/vdots-update` | CLI script: update, clean, test, diff |
| `./bin/vdots-update -c` | CLI script: update, test, and auto-commit |

## Formatting & Diagnostics

| Key | Action |
|-----|--------|
| `<leader>f` | Format buffer (conform.nvim, any mode) |
| `<leader>xx` | Trouble diagnostics toggle |
| `<leader>xX` | Trouble buffer diagnostics |
| `<leader>cs` | Trouble symbols |
| `<leader>cl` | Trouble LSP definitions/references |
| `<leader>xL` | Trouble location list |
| `<leader>xQ` | Trouble quickfix |
| `<leader>xq` | Toggle the quickfix list |

## Testing (Neotest)

| Key | Action |
|-----|--------|
| `<leader>tr` | Run nearest test |
| `<leader>tf` | Run all tests in file |
| `<leader>tl` | Re-run last test |
| `<leader>ts` | Toggle test summary sidebar |
| `<leader>to` | Show test output (float) |
| `<leader>tO` | Toggle persistent output panel |
| `<leader>tS` | Stop test run |

## Debugging (DAP)

| Key | Action |
|-----|--------|
| `<leader>db` | Toggle breakpoint |
| `<leader>dc` | Continue |
| `<leader>di` | Step into |
| `<leader>do` | Step over |
| `<leader>du` | Toggle DAP UI |
| `<leader>dr` | Open REPL |
| `<leader>dt` | Terminate session |

## AI & Local LLM

| Key | Action |
|-----|--------|
| `<leader>aia` | CodeCompanion action menu |
| `<leader>aic` | CodeCompanion chat |
| `<leader>aiq` | Local LLM query on buffer / selection |
| `<leader>aiE` | Local LLM explain buffer / selection |
| `<leader>air` | Local LLM review buffer / selection |
| `:Llm {task}` | Local LLM command |

## zdots Platform Integration

| Key / Command | Action |
|---------------|--------|
| `:ZdotsIngest` | Ingest current buffer into zdots context engine |
| `:ZdotsStatus` | zdots platform status in a floating window |

## Todo Comments

| Key | Action |
|-----|--------|
| `]t` | Next todo comment |
| `[t` | Previous todo comment |
| `<leader>st` | Search todos (Telescope) |

## Treesitter Text Objects

| Key | Object |
|-----|--------|
| `af` / `if` | Function outer / inner |
| `ac` / `ic` | Class outer / inner |
| `ab` / `ib` | Block outer / inner |
| `]m` / `[m` | Jump to next / prev function start |
| `]M` / `[M` | Jump to next / prev function end |

## Commands

| Command | Action |
|---------|--------|
| `:Ack [query]` | Ripgrep search into quickfix list |
| `:Ag [query]` | Ripgrep search into quickfix list |
| `:Rg [query]` | Ripgrep search into quickfix list |
| `:PackUpdate` | Interactive plugin update review buffer |
| `:PackSync` | Sync plugins to lockfile revisions |
| `:PackClean` | Prune unmanaged plugins from disk |
| `:PackStatus` | Display active plugin summary toast |
| `:NvimUsage` | Display typing telemetry & friction report |
| `:NvimErrors` | Open recent error log with diagnostic context |
| `:Reload` | Re-source `$MYVIMRC` |
| `:Vimrc` / `:Svimrc` / `:Tvimrc` / `:Vvimrc` | Edit / split / tab / vsplit vimrc |
| `:Zshenv` / `:Szshenv` / `:Tzshenv` / `:Vzshenv` | Edit / split / tab / vsplit `.zshenv` |
| `:ZdotsIngest` | Ingest current buffer into zdots |
| `:ZdotsStatus` | Platform status float |
| `:Format [formatter]` | Run buffer formatter or specify formatter by name (`:Format!`) |
| `:Prettier` | Format buffer or visual selection with Prettier (`:Prettier!`) |
| `:ConformInfo` | Show conform.nvim formatter info |
| `:FormatToggle` | Format on save off or on (`!` for this buffer only) |
| `:VdotsTrust` / `:VdotsUntrust` | Let this project run its own tools, or stop |
| `:checkhealth editor` | Every tool the config calls, by source |
| `:NERDTree` / `:Explorer` | Open explorer sidebar focused on current file |
| `:NERDTreeToggle` / `:ExplorerToggle` | Toggle explorer sidebar, focusing current file |
| `:NERDTreeFind` / `:ExplorerFind` | Reveal and focus current file in explorer sidebar |
| `:NERDTreeFocus` / `:ExplorerFocus` | Focus explorer sidebar on current file |

## Git (continued)

| Key | Action |
|-----|--------|
| `<leader>gg` | Open LazyGit (Snacks) |

## Terminal

See [Terminal](Terminal.md) for the full terminal reference.

| Key | Mode | Action |
|-----|------|--------|
| `<C-/>` | normal, terminal | Toggle main terminal (opens and hides) |
| `<C-1>` | normal, terminal | Toggle terminal slot 1 |
| `<C-2>` | normal, terminal | Toggle terminal slot 2 |
| `<C-3>` | normal, terminal | Toggle terminal slot 3 |
| `<Esc><Esc>` | terminal | Exit terminal mode |
| `<C-h/j/k/l>` | terminal | Navigate to adjacent split |
