local config = require('agent.config')
local formats = require('agent.formats')
local tools = require('agent.tools')

local M = {}

local defaults = {
  changes = 'Can you review my changes?',
  diagnostics = 'Can you help me fix the diagnostics in {file}?\n{file_diagnostics}',
  document = 'Add documentation to {this}',
  explain = 'Explain {this}',
  fix = 'Can you fix {this}?',
  optimize = 'How can {this} be optimized?',
  quickfix = 'Can you fix these issues?\n{qflist}',
  review = 'Can you review {file} for any issues or improvements?',
  tests = 'Can you write tests for {this}?',
}

---@param name string
---@return string?
function M.get(name)
  local prompt = config.options.prompts[name]
  if prompt == nil then prompt = defaults[name] end
  return prompt or nil
end

---@return string[]
function M.names()
  local names = vim.tbl_filter(function(name)
    return M.get(name) ~= nil
  end, vim.tbl_keys(vim.tbl_extend('force', defaults, config.options.prompts)))
  table.sort(names)
  return names
end

local function scope(buf)
  local ok, parser =
    pcall(vim.treesitter.get_parser, buf, nil, { error = false })
  if not ok or not parser then return end
  if not pcall(function()
    parser:parse()
  end) then return end
  local found, node = pcall(vim.treesitter.get_node, { bufnr = buf })
  if not found then return end
  while node do
    local kind = node:type()
    if
      not kind:find('call')
      and not kind:find('invocation')
      and (
        kind:find('function')
        or kind:find('method')
        or kind:find('class')
        or kind:find('_item$')
      )
    then
      local first, _, last, col = node:range()
      if col == 0 and last > first then last = last - 1 end
      return first + 1, last + 1
    end
    node = node:parent()
  end
end

---@class agent.Prompt
---@field values table<string, fun(cwd: string, tool: agent.Tool): string>
---@field sources integer[]
---@field invalid boolean
---@field diagnostics? vim.Diagnostic[]

---@param buf integer
---@param region? table
---@return agent.Prompt?
---@return string? error
function M.capture(buf, region)
  local values, diagnostics = {}, nil
  local name = vim.api.nvim_buf_get_name(buf)
  local line = vim.api.nvim_win_get_cursor(0)[1]
  if region then
    values.this = formats.region(region)
    if not values.this then return nil, 'invalid selection' end
  end
  if name ~= '' and vim.bo[buf].buftype == '' then
    values.file = function(cwd, tool)
      return tools.reference(tool, cwd, name)
    end
    if not values.this then
      local first, last = scope(buf)
      values.this = function(cwd, tool)
        return tools.reference(tool, cwd, name, first or line, last)
      end
    end
    local all = formats.diagnostics(buf)
    if #all > 0 then
      diagnostics = all
      values.file_diagnostics = function(cwd, tool)
        return formats.diagnostic_list(tools.reference(tool, cwd, name), all)
      end
    end
  end
  local entries, sources, invalid = formats.quickfix(vim.fn.getqflist())
  if #entries > 0 then
    values.qflist = function(cwd, tool)
      return formats.quickfix_text(entries, cwd, tool)
    end
  end
  return {
    values = values,
    sources = sources,
    invalid = invalid,
    diagnostics = diagnostics,
  }
end

return M
