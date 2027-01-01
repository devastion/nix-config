local config = require('agent.config')

local tools = {}

---@class agent.Tool
---@field name string
---@field continue string[]
---@field resume string[]
---@field resume_command? string
---@field session string[]
---@field quote fun(path: string): string
---@field lines? string

---@param path string
---@return string
local function quoted(path)
  return path:find('%s') and ('@"%s"'):format(path) or '@' .. path
end

---@type table<string, agent.Tool>
local defaults = {
  agy = {
    name = 'agy',
    continue = { '--continue' },
    resume = {},
    resume_command = '/resume',
    session = { '--resume' },
    quote = function(path)
      return '@' .. path:gsub('[%s\\]', '\\%0')
    end,
  },
  claude = {
    name = 'claude',
    continue = { '--continue' },
    resume = { '--resume' },
    session = { '--resume' },
    quote = quoted,
    lines = '#L',
  },
  codex = {
    name = 'codex',
    continue = { 'resume', '--last' },
    resume = { 'resume' },
    session = { 'resume' },
    quote = function(path)
      return path:find('%s') and ('"%s"'):format(path) or '@' .. path
    end,
  },
  pi = {
    name = 'pi',
    continue = { '--continue' },
    resume = { '--resume' },
    session = { '--session' },
    quote = quoted,
  },
}

---@param name string
---@return agent.Tool?
function tools.get(name)
  local tool = config.options.tools[name]
  if tool == nil then tool = defaults[name] end
  return tool or nil
end

---@return string[]
function tools.installed()
  local names = vim.tbl_filter(function(name)
    return tools.get(name) ~= nil and vim.fn.executable(name) == 1
  end, vim.tbl_keys(vim.tbl_extend('force', defaults, config.options.tools)))
  table.sort(names)
  return names
end

---@param tool agent.Tool
---@param action? 'continue'|'resume'|'session'
---@param id? string
---@return string[]
function tools.command(tool, action, id)
  local command = { tool.name }
  if action then vim.list_extend(command, tool[action]) end
  if id then command[#command + 1] = id end
  return command
end

---@param tool? agent.Tool
---@param cwd? string
---@param name string
---@param first? integer
---@param last? integer
---@return string
function tools.reference(tool, cwd, name, first, last)
  local path = cwd and vim.fs.relpath(cwd, name) or name
  local reference = (tool and tool.quote or quoted)(path)
  if not first then return reference end
  local range = last and last ~= first and ('%d-%d'):format(first, last)
    or tostring(first)
  return reference .. (tool and tool.lines or ' L') .. range
end

return tools
