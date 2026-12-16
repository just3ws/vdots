-- lua/editor/workext.lua — the machine's work-extension layer, as zdots has it.
--
-- zdots sources ${ZDOTS_WORK_EXT:-~/.config/zdots-work}/init.zsh (conf.d/31-work-ext.zsh).
-- vdots does the same for Neovim: <ext>/nvim joins the runtimepath (so its lua/,
-- ftplugin/ and lsp/ folders work as usual) and <ext>/nvim/init.lua runs last, after
-- every plugin is set up. Employer configuration stays out of this public repo.
-- No folder means a personal machine: a silent no-op.

local M = {}

---The extension's Neovim folder for an environment.
---@param env table<string, string?>
---@return string
function M.dir(env)
  local base = env.ZDOTS_WORK_EXT
  if not base or base == "" then
    base = (env.HOME or "") .. "/.config/zdots-work"
  end
  return base .. "/nvim"
end

---Load the extension if it exists.
---@param env? table<string, string?> defaults to the process environment
---@return boolean loaded
function M.load(env)
  local dir = M.dir(env or { ZDOTS_WORK_EXT = vim.env.ZDOTS_WORK_EXT, HOME = vim.env.HOME })
  if vim.fn.isdirectory(dir) == 0 then
    return false
  end
  vim.opt.runtimepath:append(dir)
  M.loaded = dir
  local init = dir .. "/init.lua"
  if vim.uv.fs_stat(init) then
    local ok, err = pcall(dofile, init)
    if not ok then
      vim.notify("work extension: " .. tostring(err), vim.log.levels.ERROR)
    end
  end
  return true
end

return M
