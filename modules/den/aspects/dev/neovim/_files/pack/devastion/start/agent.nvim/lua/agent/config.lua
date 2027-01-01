local config = { configured = false }

---@alias agent.Layout 'float'|'right'

---@class agent.Options
---@field is_secret? fun(source: integer|string): boolean
---@field on_reveal? fun(buf: integer)
---@field on_open? fun(name: string, close: fun())
---@field tools? table<string, agent.Tool|false>
---@field prompts? table<string, string|false>
---@field layout? agent.Layout
---@field size? table<agent.Layout, number>

---@class agent.Config
---@field is_secret fun(source: integer|string): boolean
---@field on_reveal fun(buf: integer)
---@field on_open fun(name: string, close: fun())
---@field tools table<string, agent.Tool|false>
---@field prompts table<string, string|false>
---@field layout agent.Layout
---@field size table<agent.Layout, number>
config.options = {
  is_secret = function()
    return true
  end,
  on_reveal = function() end,
  on_open = function(name, close)
    require('agent.float').only(name, close)
  end,
  tools = {},
  prompts = {},
  layout = 'float',
  size = { float = 0.8, right = 0.4 },
}

---@param options? agent.Options
function config.setup(options)
  options = options or {}
  for name in pairs(options) do
    if config.options[name] == nil then
      error('agent: unknown option: ' .. tostring(name), 2)
    end
  end
  vim.validate('is_secret', options.is_secret, 'function', true)
  vim.validate('on_reveal', options.on_reveal, 'function', true)
  vim.validate('on_open', options.on_open, 'function', true)
  vim.validate('tools', options.tools, 'table', true)
  for name, tool in pairs(options.tools or {}) do
    if tool and tool.name ~= name then
      error('agent: the key and name of a tool differ: ' .. name, 2)
    end
  end
  vim.validate('prompts', options.prompts, 'table', true)
  for name, prompt in pairs(options.prompts or {}) do
    vim.validate('prompts.' .. name, prompt, function(value)
      return value == false or type(value) == 'string'
    end, 'string or false')
  end
  vim.validate('layout', options.layout, function(value)
    return config.options.size[value] ~= nil
  end, true, 'float or right')
  vim.validate('size', options.size, 'table', true)
  for name, size in pairs(options.size or {}) do
    if config.options.size[name] == nil then
      error('agent: unknown layout: ' .. tostring(name), 2)
    end
    vim.validate('size.' .. name, size, function(value)
      return type(value) == 'number' and value > 0 and value <= 1
    end, 'number above 0, up to 1')
  end
  local size = vim.tbl_extend('force', config.options.size, options.size or {})
  config.options = vim.tbl_extend('force', config.options, options)
  config.options.size = size
  config.configured = true
end

return config
