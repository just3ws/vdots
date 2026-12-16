-- lua/editor/lsp.lua — language servers for the work I do.
--
-- Rails:  Ruby (ruby_lsp runs the bundle's RuboCop and Sorbet-aware features),
--         JavaScript with Flow (vtsls for navigation; its JS checks are off where
--         a .flowconfig is), YAML (Buildkite).
-- TS 7:   TypeScript 7 ships its own server (`tsc --lsp`), so those roots get
--         `tsc` and vtsls stays away.
-- Shell:  zsh, bash and bats (bashls, which runs shellcheck). Go: gopls.
-- Docs:   Markdown everywhere (marksman).
--
-- The predicates are pure over a root directory; setup() is the only effect.

local M = {}

M.servers = {
  "lua_ls",
  "gopls",
  "ruby_lsp",
  "bashls",
  "yamlls",
  "marksman",
  "vtsls",
  "tsc",
}

local function read_json(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok or #lines == 0 then
    return nil
  end
  local decoded_ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  return decoded_ok and data or nil
end

---Major version of the TypeScript a project installs, or nil.
---@param root string
---@return integer?
function M.ts_major(root)
  local pkg = read_json(root .. "/node_modules/typescript/package.json")
  local version = pkg and vim.version.parse(pkg.version or "")
  return version and version.major or nil
end

---TypeScript 7+ (the native compiler and its own language server).
---@param root string
---@return boolean
function M.native_ts(root)
  return (M.ts_major(root) or 0) >= 7
end

---A Flow project: vtsls would flag every type annotation in its .js files.
---@param root string
---@return boolean
function M.flow_root(root)
  return vim.uv.fs_stat(root .. "/.flowconfig") ~= nil
end

local function trusted(root)
  return require("editor.trust").trusted(root)
end

local JS_ROOT_MARKERS =
  { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock", ".git" }

local function js_root(bufnr)
  return vim.fs.root(bufnr, JS_ROOT_MARKERS) or vim.fn.getcwd()
end

M.configs = {
  -- go.mod's toolchain line downloads and runs another Go: not in an untrusted root.
  gopls = {
    cmd = function(dispatchers, config)
      local root = (config or {}).root_dir
      return vim.lsp.rpc.start({ "gopls" }, dispatchers, {
        cwd = root,
        env = require("editor.trust").go_env(root),
      })
    end,
    settings = {
      gopls = {
        usePlaceholders = true,
        completeUnimported = true,
        staticcheck = true,
        gofumpt = false,
        analyses = { unusedparams = true, shadow = true, nilness = true, unusedwrite = true },
        hints = {
          assignVariableTypes = true,
          compositeLiteralFields = true,
          constantValues = true,
          parameterNames = true,
          rangeVariableTypes = true,
        },
      },
    },
  },
  lua_ls = {
    settings = {
      Lua = { diagnostics = { globals = { "vim" } }, workspace = { checkThirdParty = false } },
    },
  },
  -- "auto" picks ruby-lsp's own RuboCop integration (rubocop_internal) when the
  -- project's bundle has RuboCop, for formatting and diagnostics alike. Naming
  -- "rubocop" would load RuboCop's add-on instead, and with RuboCop 1.82 that one
  -- crashes on the first edit ("internal error for the Layout/IndentationWidth cop").
  -- ruby-lsp builds a bundle from the project's Gemfile, so the root must be trusted.
  ruby_lsp = {
    init_options = { formatter = "auto" },
    root_dir = function(bufnr, on_dir)
      local root = vim.fs.root(bufnr, { "Gemfile", ".git" })
      if trusted(root) then
        on_dir(root)
      end
    end,
  },
  bashls = {
    filetypes = { "bash", "sh", "bats" },
    settings = { bashIde = { shellcheckArguments = "--external-sources" } },
  },
  yamlls = {
    settings = {
      yaml = {
        keyOrdering = false,
        schemaStore = { enable = true },
        schemas = {
          ["https://raw.githubusercontent.com/buildkite/pipeline-schema/main/schema.json"] = {
            ".buildkite/*.yml",
            ".buildkite/**/*.yml",
          },
        },
      },
    },
  },
  vtsls = {
    root_dir = function(bufnr, on_dir)
      local root = js_root(bufnr)
      if not M.native_ts(root) then
        on_dir(root)
      end
    end,
    on_init = function(client)
      local root = client.root_dir
      local extra = {}
      if root and M.flow_root(root) then
        extra.javascript = { validate = { enable = false } }
      end
      if trusted(root) then
        extra.vtsls = { autoUseWorkspaceTsdk = true }
      end
      if next(extra) then
        client.settings = vim.tbl_deep_extend("force", client.settings or {}, extra)
        client:notify("workspace/didChangeConfiguration", { settings = client.settings })
      end
    end,
    settings = {
      typescript = {
        inlayHints = {
          parameterNames = { enabled = "literals" },
          variableTypes = { enabled = true },
          returnTypes = { enabled = true },
        },
      },
      -- The workspace's TypeScript is the project's code: on only in trusted roots (on_init).
      vtsls = { autoUseWorkspaceTsdk = false },
    },
  },
  tsc = {
    root_dir = function(bufnr, on_dir)
      local root = js_root(bufnr)
      if M.native_ts(root) and trusted(root) then
        on_dir(root)
      end
    end,
    cmd = function(dispatchers, config)
      local local_tsc = vim.fs.joinpath((config or {}).root_dir or "", "node_modules/.bin/tsc")
      local bin = vim.fn.executable(local_tsc) == 1 and local_tsc or "tsc"
      return vim.lsp.rpc.start({ bin, "--lsp", "--stdio" }, dispatchers)
    end,
  },
}

function M.setup()
  for name, config in pairs(M.configs) do
    vim.lsp.config(name, config)
  end
  vim.lsp.enable(M.servers)
end

return M
