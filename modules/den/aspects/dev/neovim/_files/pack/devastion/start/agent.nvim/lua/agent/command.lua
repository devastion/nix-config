local M = {}

local function call(method)
  return function(agent)
    return agent[method]()
  end
end

local function send(method)
  return function(agent, _, opts)
    return agent[method]({ focus = not opts.bang })
  end
end

local context_kinds = { 'file', 'quickfix', 'selection' }
local draft_kinds = { 'file', 'note', 'quickfix', 'selection' }
local draft_actions = {
  add = { range = true, arg = true },
  discard = {},
  down = { index = true, arg = true },
  edit = { index = true, arg = true, text = true },
  open = {},
  paste = { bang = true },
  recapture = { index = true, arg = true },
  remove = { index = true, arg = true },
  target = {},
  up = { index = true, arg = true },
}

local function run_draft(agent, _, opts)
  local args = opts.fargs
  local name = args[2] or 'open'
  local action = draft_actions[name]
  if not action then error('Agent: unknown draft action: ' .. name, 0) end
  if opts.bang and not action.bang then
    error('Agent: only draft paste accepts !', 0)
  end
  if opts.range > 0 and not (action.range and args[3] == 'selection') then
    error('Agent: only draft add selection accepts a range', 0)
  end
  local draft_opts = { focus = not opts.bang }
  if name == 'add' then
    draft_opts.kind = args[3]
    if not vim.tbl_contains(draft_kinds, draft_opts.kind) then
      error('Agent: expected draft add {file|note|quickfix|selection}', 0)
    end
    if draft_opts.kind == 'note' and #args > 3 then
      draft_opts.text = table.concat(args, ' ', 4)
    elseif #args > 3 then
      error('Agent: only draft add note accepts text', 0)
    elseif draft_opts.kind == 'selection' then
      draft_opts.range = { opts.line1, opts.line2 }
    end
  elseif action.index then
    local index = tonumber(args[3])
    if not index or index < 1 or index % 1 ~= 0 then
      error('Agent: expected a positive draft item index', 0)
    end
    if #args > 3 then
      if not action.text then
        error('Agent: draft ' .. name .. ' accepts only an index', 0)
      end
      draft_opts.text = table.concat(args, ' ', 4)
    end
    draft_opts.index = index
  elseif not action.arg and #args > 2 then
    error('Agent: draft ' .. name .. ' does not accept an argument', 0)
  end
  return agent.draft(name, draft_opts)
end

local actions = {
  close = { run = call('close') },
  context = {
    arg = 'context',
    range = true,
    run = function(agent, arg, opts)
      if arg and not vim.tbl_contains(context_kinds, arg) then
        error('Agent: expected context {file|quickfix|selection}', 0)
      end
      if opts.range > 0 and arg and arg ~= 'selection' then
        error('Agent: only context selection accepts a range', 0)
      end
      return agent.context({
        kind = arg,
        range = opts.range > 0 and { opts.line1, opts.line2 } or nil,
      })
    end,
  },
  continue = { run = call('continue') },
  diagnostics = { bang = true, run = send('send_line_diagnostics') },
  draft = { bang = true, range = true, arg = 'draft', run = run_draft },
  file = { bang = true, run = send('send_file') },
  files = { run = call('pick_files') },
  focus = { run = call('focus') },
  hide = { run = call('hide') },
  label = {
    arg = 'label',
    run = function(agent, arg)
      return agent.label(arg)
    end,
  },
  layout = {
    arg = 'layout',
    run = function(agent, arg)
      return agent.layout(arg)
    end,
  },
  model = { run = call('model') },
  new = {
    arg = 'dir',
    run = function(agent, arg)
      return agent.new(arg)
    end,
  },
  new_in = { run = call('new_in') },
  next = { run = call('next') },
  open = {
    arg = 'session',
    run = function(agent, arg)
      return agent.open_session(arg)
    end,
  },
  prev = { run = call('prev') },
  prompt = {
    bang = true,
    range = true,
    arg = 'prompt',
    run = function(agent, arg, opts)
      return agent.send_prompt(arg, {
        focus = not opts.bang,
        range = opts.range > 0 and { opts.line1, opts.line2 } or nil,
      })
    end,
  },
  quickfix = { bang = true, run = send('send_quickfix') },
  resume = { run = call('resume') },
  selection = {
    bang = true,
    range = true,
    run = function(agent, _, opts)
      return agent.send_lines(opts.line1, opts.line2, { focus = not opts.bang })
    end,
  },
  select = {
    arg = 'index',
    run = function(agent, arg)
      local index = tonumber(arg)
      if arg and (not index or index < 1 or index % 1 ~= 0) then
        error('Agent: expected a positive agent session index', 0)
      end
      return agent.select(index)
    end,
  },
  toggle = { run = call('toggle') },
  words = { run = call('pick_words') },
}

local function matches(choices, lead)
  return vim.tbl_filter(function(item)
    return vim.startswith(item, lead)
  end, choices)
end

local function names(specs, bang, range)
  local result = {}
  for name, spec in pairs(specs) do
    if (not bang or spec.bang) and (not range or spec.range) then
      result[#result + 1] = name
    end
  end
  table.sort(result)
  return result
end

function M.run(opts)
  local name = opts.fargs[1] or 'toggle'
  local action = actions[name]
  if not action then error('Agent: unknown action: ' .. name, 0) end
  if opts.range > 0 and not action.range then
    error('Agent: ' .. name .. ' does not accept a range', 0)
  end
  if opts.bang and not action.bang then
    error('Agent: ' .. name .. ' does not accept !', 0)
  end
  local arg = #opts.fargs > 1 and table.concat(opts.fargs, ' ', 2) or nil
  if arg and not action.arg then
    error('Agent: ' .. name .. ' does not accept an argument', 0)
  end
  return action.run(require('agent'), arg, opts)
end

---@param lead string
---@param line string
---@param cursor integer
---@return string[]
function M.complete(lead, line, cursor)
  local prefix, tail = line:sub(1, cursor):match('^(.-Agent!?)%s+(.*)$')
  if not prefix then return {} end
  local ok, parsed = pcall(vim.api.nvim_parse_cmd, prefix .. ' x', {})
  if not ok then return {} end
  local bang, range = parsed.bang, #(parsed.range or {}) > 0
  local words =
    vim.split(tail:sub(1, #tail - #lead), '%s+', { trimempty = true })
  local position = #words + 1
  if position == 1 then
    local candidates = names(actions, bang, range)
    if bang and range then
      candidates = vim.tbl_filter(function(name)
        return name ~= 'draft'
      end, candidates)
    end
    return matches(candidates, lead)
  end
  local action = actions[words[1]]
  if
    not action
    or (bang and not action.bang)
    or (range and not action.range)
  then
    return {}
  end
  local agent = package.loaded['agent']
  if action.arg == 'draft' then
    if position == 2 then
      return matches(names(draft_actions, bang, range), lead)
    end
    if position ~= 3 or bang then return {} end
    if words[2] == 'add' then
      return matches(range and { 'selection' } or draft_kinds, lead)
    end
    local sub = draft_actions[words[2]]
    if not range and sub and sub.index and agent then
      return matches(agent.complete_indexes(words[2]), lead)
    end
  elseif position == 2 then
    if action.arg == 'context' then
      return matches(range and { 'selection' } or context_kinds, lead)
    end
    if action.arg == 'dir' then
      return vim.tbl_map(function(path)
        return vim.fn.escape(path, ' \t\\')
      end, vim.fn.getcompletion((lead:gsub('\\([ \t\\])', '%1')), 'dir'))
    end
    if action.arg == 'index' and agent then
      return matches(agent.complete_indexes('select'), lead)
    end
    if action.arg == 'prompt' then
      return matches(require('agent.prompts').names(), lead)
    end
    if action.arg == 'layout' then
      return matches({ 'float', 'right' }, lead)
    end
  end
  return {}
end

return M
