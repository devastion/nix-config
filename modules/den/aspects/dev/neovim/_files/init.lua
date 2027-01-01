local started = vim.uv.hrtime()
vim.loader.enable()

vim.g.mapleader = ' '
vim.g.maplocalleader = '\\'

require('devastion.config.autocmds.secret')

local tried = {} ---@type table<string, true>

---@param name string
local function load(name)
  if tried[name] then return end
  tried[name] = true
  local ok, err = xpcall(require, debug.traceback, name)
  if ok then return end
  vim.schedule(function()
    vim.notify(('%s: %s'):format(name, err), vim.log.levels.ERROR)
  end)
end

load('devastion.config.options')
load('devastion.plugins.tokyonight')

local util = require('devastion.utils')
for _, folder in ipairs({ 'plugins', 'config.usercmds', 'config' }) do
  for _, name in ipairs(util.modules(folder)) do
    load(name)
  end
end

vim.g.config_load_ms = (vim.uv.hrtime() - started) / 1e6
