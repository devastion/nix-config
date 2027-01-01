local buffer = require('agent.buffer')
local capture = require('agent.capture')
local formats = require('agent.formats')
local prompts = require('agent.prompts')
local tools = require('agent.tools')

local send = {}

---@return string?
local function visual_mode()
  local mode = vim.fn.mode()
  return vim.list_contains({ 'v', 'V', '\22' }, mode) and mode or nil
end

---@param mode string
---@return table
local function visual_region(mode)
  return {
    buf = vim.api.nvim_get_current_buf(),
    from = vim.fn.getpos('v'),
    to = vim.fn.getpos('.'),
    type = mode,
  }
end

---@param opts? { focus?: boolean }
---@return boolean
local function focus(opts)
  return not opts or opts.focus ~= false
end

---@class agent.SendHost
---@field report fun(message: string): false
---@field send fun(format: string|(fun(cwd: string, tool: agent.Tool): string), sources: integer[], opts: agent.DeliveryOptions): boolean
---@field default_directory fun(): string

---@param host agent.SendHost
---@return table
function send.new(host)
  local A = {}

  ---@param source agent.Source
  ---@return boolean
  local function leave_visual(source)
    vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
    return buffer.unchanged(source)
      or host.report('context source changed; message not sent')
  end

  ---@return string?
  local function file_name()
    local name = vim.api.nvim_buf_get_name(0)
    if name == '' or vim.bo.buftype ~= '' then
      host.report('current buffer is not a file')
    elseif name:find('%c') then
      host.report('file name contains control characters')
    else
      return name
    end
  end

  ---@param opts? { focus?: boolean }
  function A.send_file(opts)
    local name = file_name()
    if not name then return false end
    return host.send(function(cwd, tool)
      return tools.reference(tool, cwd, name) .. ' '
    end, { 0 }, { focus = focus(opts), description = 'a file reference' })
  end

  ---@param region table
  ---@param focused boolean
  ---@param visual? boolean
  local function send_region(region, focused, visual)
    local source = buffer.snapshot(region.buf)
    if not source then return host.report('invalid context source') end
    local format = formats.region(region)
    if not format then return host.report('invalid selection') end
    if visual and not leave_visual(source) then return false end
    return host.send(
      format,
      { region.buf },
      { focus = focused, description = 'a selection' }
    )
  end

  ---@param opts? { focus?: boolean }
  function A.send_visual(opts)
    local mode = visual_mode()
    if not mode then return host.report('no visual selection') end
    return send_region(visual_region(mode), focus(opts), true)
  end

  ---@param first integer
  ---@param last integer
  ---@param opts? { focus?: boolean }
  function A.send_lines(first, last, opts)
    local region = capture.line_region(first, last)
    if not region then return host.report('invalid selection range') end
    return send_region(region, focus(opts))
  end

  ---@param buf integer
  ---@param diagnostics vim.Diagnostic[]
  ---@param opts? vim.diagnostic.GetOpts
  ---@return boolean
  local function same_diagnostics(buf, diagnostics, opts)
    return vim.api.nvim_buf_is_valid(buf)
        and vim.deep_equal(diagnostics, formats.diagnostics(buf, opts))
      or host.report('diagnostics changed; message not sent')
  end

  ---@param opts? { focus?: boolean }
  function A.send_line_diagnostics(opts)
    local name = file_name()
    if not name then return false end
    local buf = vim.api.nvim_get_current_buf()
    local line = vim.api.nvim_win_get_cursor(0)[1]
    local here = { lnum = line - 1 }
    local diagnostics = formats.diagnostics(buf, here)
    if #diagnostics == 0 then
      return host.report('no diagnostics on this line')
    end
    return host.send(function(cwd, tool)
      local header = tools.reference(tool, cwd, name, line)
      return formats.diagnostic_list(header, diagnostics, false)
    end, { buf }, {
      focus = focus(opts),
      description = formats.count(#diagnostics, 'diagnostic'),
      validate = function()
        return same_diagnostics(buf, diagnostics, here)
      end,
    })
  end

  ---@param list { id: integer, changedtick: integer }
  ---@return boolean
  local function same_quickfix(list)
    return capture.quickfix_unchanged(list)
      or host.report('quickfix list changed; message not sent')
  end

  ---@param opts? { focus?: boolean }
  function A.send_quickfix(opts)
    local list = vim.fn.getqflist({ id = 0, changedtick = 0 })
    local item, err = capture.quickfix(vim.fn.getqflist())
    if not item then return host.report(err) end
    return host.send(item.format, item.sources, {
      focus = focus(opts),
      description = item.description,
      validate = function()
        return same_quickfix(list)
      end,
    })
  end

  ---@param name? string
  ---@param opts? { focus?: boolean, range?: integer[] }
  function A.send_prompt(name, opts)
    local buf = vim.api.nvim_get_current_buf()
    local mode, region = visual_mode(), nil
    if opts and opts.range then
      region = capture.line_region(opts.range[1], opts.range[2])
      if not region then return host.report('invalid selection range') end
    elseif mode then
      region = visual_region(mode)
    end
    local cwd = host.default_directory()
    local list = vim.fn.getqflist({ id = 0, changedtick = 0 })
    local captured, err = prompts.capture(buf, region)
    if not captured then return host.report(err) end
    local snapshots = {} ---@type agent.Source[]
    for _, source in ipairs(vim.list_extend({ buf }, captured.sources)) do
      local snapshot = buffer.snapshot(source)
      if not snapshot then return host.report('invalid context source') end
      snapshots[#snapshots + 1] = snapshot
    end
    if mode and not leave_visual(snapshots[1]) then return false end

    ---@param choice? string
    local function use(choice)
      if not choice then return end
      local template = prompts.get(choice)
      if not template then return host.report('unknown prompt: ' .. choice) end
      local uses = {}
      for key in template:gmatch('{([%w_]+)}') do
        if not captured.values[key] then
          return host.report('nothing to fill {' .. key .. '} here')
        end
        uses[key] = true
      end
      if uses.qflist and captured.invalid then
        return host.report('invalid quickfix source')
      end
      local sources = {}
      for index, source in ipairs(snapshots) do
        if index == 1 or uses.qflist then
          if not buffer.unchanged(source) then
            return host.report('context source changed; message not sent')
          end
          sources[#sources + 1] = source.buf
        end
      end
      return host.send(
        function(folder, tool)
          return template:gsub('{([%w_]+)}', function(key)
            return captured.values[key](folder, tool)
          end) .. ' '
        end,
        sources,
        {
          cwd = cwd,
          focus = focus(opts),
          description = 'a prompt',
          validate = function()
            if uses.qflist and not same_quickfix(list) then return false end
            return not uses.file_diagnostics
              or same_diagnostics(buf, captured.diagnostics)
          end,
        }
      )
    end
    if name then return use(name) end
    vim.ui.select(prompts.names(), {
      prompt = 'Agent prompt:',
      format_item = function(item)
        return ('%s  %s'):format(item, (prompts.get(item):gsub('%s+', ' ')))
      end,
    }, use)
    return true
  end

  return A
end

return send
