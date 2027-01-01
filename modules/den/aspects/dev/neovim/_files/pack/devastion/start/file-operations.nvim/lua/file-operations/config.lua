local config = { configured = false }

---@class file_operations.Options
---@field is_secret? fun(buf: integer): boolean
---@field on_secret_copy? fun(buf: integer)

---@class file_operations.Config
---@field is_secret fun(buf: integer): boolean
---@field on_secret_copy fun(buf: integer)
config.options = {
  is_secret = function()
    return true
  end,
  on_secret_copy = function() end,
}

---@param options? file_operations.Options
function config.setup(options)
  options = options or {}
  for name, value in pairs(options) do
    if config.options[name] == nil then
      error('file-operations: unknown option: ' .. tostring(name), 2)
    end
    vim.validate(name, value, 'function')
  end
  config.options = vim.tbl_extend('force', config.options, options)
  config.configured = true
end

return config
