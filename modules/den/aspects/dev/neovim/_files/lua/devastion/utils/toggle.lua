local util = require('devastion.utils')

local toggle = {}

---@param scope 'g'|'b'
---@param name string
---@return fun(): boolean
function toggle.flag(scope, name)
  return function()
    local value = vim[scope][name]
    if value == nil then value = vim.g[name] end
    local on = value == false
    vim[scope][name] = on
    return on
  end
end

---@param name string
---@param on boolean?
function toggle.report(name, on)
  if on ~= nil then vim.notify(name .. (on and ' on' or ' off')) end
end

---@param key string
---@param name string
---@param action fun(): boolean?
function toggle.map(key, name, action)
  util.map('n', '<leader>u' .. key, function()
    toggle.report(name, action())
  end, 'Toggle ' .. name)
end

return toggle
