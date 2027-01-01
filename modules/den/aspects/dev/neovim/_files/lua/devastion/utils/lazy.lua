local util = require('devastion.utils')

local lazy = {}

local added = {} ---@type table<string, true>

---@param names string[]
---@param setup? fun()
---@return fun()
function lazy.load(names, setup)
  local state ---@type 'loading'|'loaded'?
  local function load()
    if state then return end
    state = 'loading'
    local ok, err = pcall(function()
      for _, name in ipairs(names) do
        if not added[name] then
          vim.cmd.packadd(name)
          added[name] = true
        end
      end
      if setup then setup() end
    end)
    state = ok and 'loaded' or nil
    if not ok then error(err, 0) end
  end
  return load
end

---@param name 'input'|'select'
---@param load fun()
function lazy.ui(name, load)
  local original = vim.ui[name]
  local function wrapper(...)
    local ok, err = pcall(load)
    if not ok then
      vim.notify(
        ('vim.ui.%s uses the built-in one: %s'):format(name, err),
        vim.log.levels.ERROR
      )
    end
    local current = vim.ui[name]
    return (current == wrapper and original or current)(...)
  end
  vim.ui[name] = wrapper
end

---@param name string
---@param events string|string[]
---@param load fun()
---@param pattern? string|string[]
function lazy.on(name, events, load, pattern)
  vim.api.nvim_create_autocmd(events, {
    group = util.group('load.' .. name),
    pattern = pattern,
    once = true,
    desc = 'Load ' .. name,
    callback = load,
  })
end

---@param load fun()
function lazy.later(load)
  vim.api.nvim_create_autocmd('UIEnter', {
    group = vim.api.nvim_create_augroup('devastion.later', { clear = false }),
    once = true,
    desc = 'Load after the first screen',
    callback = function()
      vim.schedule(load)
    end,
  })
end

---@param name string
---@param load fun()
function lazy.on_file(name, load)
  lazy.on(name, { 'BufReadPre', 'BufNewFile' }, function()
    if vim.v.vim_did_enter == 1 then
      load()
    else
      lazy.later(load)
    end
  end)
end

return lazy
