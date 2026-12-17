-- lua/editor/trust.lua — which project roots may run their own code.
--
-- Opening a file must not run a cloned repo's code. Tools that load code from
-- the project (bundle exec, node_modules/.bin, ruby-lsp's composed bundle,
-- TypeScript's workspace server, golangci-lint) run only in a trusted root.
-- Go tools elsewhere stay on the installed Go (M.go_env). Global tools
-- (zsh -n, selene, actionlint) run anywhere.
--
-- Trusted: this config, the zdots repo beside it, roots added with :VdotsTrust
-- (kept in the state file), and roots the work-extension layer adds with M.allow().

local M = {}

M.file = vim.fn.stdpath "state" .. "/vdots/trusted-roots"

-- Roots trusted for this session only (this config, zdots, the work layer's).
M.static = {
  vim.fn.stdpath "config",
  vim.env.ZDOTDIR or ((vim.env.HOME or "") .. "/.config/zsh"),
}

---Whether a root sits at or under one of the trusted roots.
---@param root string?
---@param list string[]
---@return boolean
function M.is_trusted(root, list)
  if not root or root == "" then
    return false
  end
  for _, trusted in ipairs(list) do
    if root == trusted or vim.startswith(root, trusted .. "/") then
      return true
    end
  end
  return false
end

---@param file? string
---@return string[]
function M.read(file)
  local ok, lines = pcall(vim.fn.readfile, file or M.file)
  if not ok then
    return {}
  end
  return vim.tbl_filter(function(l)
    return l ~= ""
  end, lines)
end

local function write(lines, file)
  file = file or M.file
  vim.fn.mkdir(vim.fs.dirname(file), "p")
  vim.fn.writefile(lines, file)
end

---@param root string
---@param file? string
function M.add(root, file)
  local lines = M.read(file)
  if not vim.tbl_contains(lines, root) then
    lines[#lines + 1] = root
  end
  write(lines, file)
end

---@param root string
---@param file? string
function M.remove(root, file)
  write(
    vim.tbl_filter(function(l)
      return l ~= root
    end, M.read(file)),
    file
  )
end

---Trust roots for this session (the work-extension layer uses this).
---@param roots string[]
function M.allow(roots)
  vim.list_extend(M.static, roots)
end

---Whether this root may run its own code.
---@param root string?
---@return boolean
function M.trusted(root)
  local list = vim.list_extend(vim.deepcopy(M.static), M.read())
  local real = root and vim.uv.fs_realpath(root) or root
  return M.is_trusted(root, list) or M.is_trusted(real, list)
end

---Stricter than M.trusted: both the path and its real path must be trusted, so a
---symlink can't lend a root trust it lacks either way.
---@param root string?
---@return boolean
function M.trusted_both(root)
  local list = vim.list_extend(vim.deepcopy(M.static), M.read())
  local real = root and vim.uv.fs_realpath(root) or root
  return M.is_trusted(root, list) and M.is_trusted(real, list)
end

---Environment for a Go tool run in this root. A go.mod `toolchain` line makes the
---go command download that Go and run it, so an untrusted root stays on the
---installed one (GOTOOLCHAIN=local). Trusted roots follow go.mod; a root
---reached through a symlink must be trusted on both sides.
---@param root string?
---@return table?
function M.go_env(root)
  if M.trusted_both(root) then
    return nil
  end
  return { GOTOOLCHAIN = "local" }
end

local ROOT_MARKERS = { "Gemfile", "package.json", "go.mod", ".git" }

function M.setup()
  local function root()
    return vim.fs.root(0, ROOT_MARKERS) or vim.fn.getcwd()
  end
  vim.api.nvim_create_user_command("VdotsTrust", function(opts)
    local r = opts.args ~= "" and vim.fn.fnamemodify(opts.args, ":p"):gsub("/$", "") or root()
    M.add(r)
    vim.notify("Trusted: " .. r .. " (reopen its files to start its tools)", vim.log.levels.INFO)
  end, { nargs = "?", complete = "dir", desc = "Trust this project to run its own tools" })
  vim.api.nvim_create_user_command("VdotsUntrust", function(opts)
    local r = opts.args ~= "" and vim.fn.fnamemodify(opts.args, ":p"):gsub("/$", "") or root()
    M.remove(r)
    vim.notify("Untrusted: " .. r, vim.log.levels.INFO)
  end, { nargs = "?", complete = "dir", desc = "Stop trusting this project" })
end

return M
