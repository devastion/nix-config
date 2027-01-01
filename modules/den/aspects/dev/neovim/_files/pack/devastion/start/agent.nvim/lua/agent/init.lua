local config = require('agent.config')
local lifecycle = require('agent.lifecycle')
local pick = require('agent.pick')
local tools = require('agent.tools')

local M = {}

M.setup = config.setup

M.settle = { interval = 100, quiet = 500, timeout = 15000 }
M.activity = { interval = 250, quiet = 2000, busy = 1000 }

local context ---@type table?
local sessions_ = lifecycle.new({
  settle = function()
    return M.settle
  end,
  activity = function()
    return M.activity
  end,
  refresh = function()
    if context then context.refresh() end
  end,
  keys = function()
    return {
      ['<M-.>'] = { 't', M.next, 'Next agent session' },
      ['<M-,>'] = { 't', M.prev, 'Previous agent session' },
      [']a'] = { 'n', M.next, 'Next agent session' },
      ['[a'] = { 'n', M.prev, 'Previous agent session' },
      q = { 'n', M.hide, 'Hide agent' },
      gf = {
        'n',
        function()
          require('agent.float').open_file(M.leave)
        end,
        'Open file under cursor',
      },
    }
  end,
})
local report = lifecycle.report
local registry, sessions, current, index_of =
  sessions_.registry, sessions_.sessions, sessions_.current, sessions_.index
local alive, state, describe, window =
  sessions_.alive, sessions_.state, sessions_.describe, sessions_.window
local target, selected = sessions_.target, sessions_.selected
local cancel_file_pick, default_directory, directory, project_for =
  sessions_.cancel_file_pick,
  sessions_.default_directory,
  sessions_.directory,
  sessions_.project_for
local ordered_sessions, remove_session, focus, wait =
  sessions_.ordered_sessions,
  sessions_.remove_session,
  sessions_.focus,
  sessions_.wait
local start_session, choose, start, with_session, type_keys =
  sessions_.start_session,
  sessions_.choose,
  sessions_.start,
  sessions_.with_session,
  sessions_.type_keys

M.hide, M.leave = window.hide, window.leave

function M.new(cwd)
  start(true, cwd)
end

---@param cwd? string
function M.new_in(cwd)
  if cwd then return M.new(cwd) end
  vim.ui.input({
    prompt = 'Agent directory: ',
    default = default_directory(),
    completion = 'dir',
  }, function(value)
    if value and vim.trim(value) ~= '' then M.new(vim.trim(value)) end
  end)
end

---@param action 'continue'|'resume'|'session'
---@param id? string
local function reopen(action, id)
  local cwd = directory(default_directory())
  if not cwd then return end
  choose(true, function(tool)
    for _, s in ipairs(sessions) do
      if alive(s) and s.cwd == cwd and s.tool == tool then
        report(tool.name .. ' is already running in this directory')
        return
      end
    end
    local command = action == 'resume' and tool.resume_command
    start_session({
      tool = tool,
      cwd = cwd,
      command = tools.command(tool, action, id),
      kind = action == 'continue' and 'continued' or 'resumed',
      menu = command and function(s)
        type_keys(s, command)
      end or nil,
    })
  end)
end

function M.continue()
  reopen('continue')
end

function M.resume()
  reopen('resume')
end

---@param id? string
function M.open_session(id)
  if id then return reopen('session', id) end
  vim.ui.input({ prompt = 'Agent session ID: ' }, function(value)
    value = vim.trim(value or '')
    if value ~= '' then reopen('session', value) end
  end)
end

---@param s agent.Session
local function open_model_picker(s)
  type_keys(s, '/model')
end

function M.model()
  local s = selected()
  if s and alive(s) then
    M.select(index_of(s))
    if s.settled then
      open_model_picker(s)
    else
      wait(s, function()
        open_model_picker(s)
      end, true)
    end
    return
  end
  local cwd = directory(default_directory())
  if not cwd then return end
  choose(false, function(tool)
    if tool.name ~= 'pi' then
      start_session({
        tool = tool,
        cwd = cwd,
        command = tools.command(tool),
        menu = open_model_picker,
      })
      return
    end
    require('agent.models').select(cwd, function(arguments)
      start_session({
        tool = tool,
        cwd = cwd,
        command = vim.list_extend(tools.command(tool), arguments),
      })
    end, report)
  end)
end

---@param label? string
function M.label(label)
  local s = selected()
  if not s then return report('no sessions') end
  ---@param value? string
  local function apply(value)
    if not value then return end
    value = vim.trim(value)
    if value:find('%c') or vim.fn.strchars(value) > 40 then
      return report('a label has at most 40 printable characters')
    end
    s.label = value ~= '' and value or nil
    window.render()
  end
  if label then return apply(label) end
  vim.ui.input(
    { prompt = 'Agent label (empty clears): ', default = s.label or '' },
    apply
  )
end

---@param index? integer
function M.select(index)
  if index then
    local s = sessions[index]
    if not s then return report('unknown session') end
    if current() ~= s then cancel_file_pick() end
    registry.select(index)
    focus(s)
    return true
  end
  if #sessions == 0 then return M.focus() end
  local choices = ordered_sessions(project_for(), function()
    return true
  end)
  vim.ui.select(choices, {
    prompt = 'Agent session:',
    format_item = function(s)
      return ('%s [%s · %s]'):format(describe(s), state(s), s.kind)
    end,
  }, function(s)
    if not s then return end
    local position = index_of(s)
    if position then
      M.select(position)
    else
      report('session is no longer available')
    end
  end)
end

---@param offset integer
local function cycle(offset)
  if #sessions == 0 then return report('no sessions') end
  M.select(registry.step(offset))
end

function M.next()
  cycle(1)
end

function M.prev()
  cycle(-1)
end

function M.focus()
  local s = selected()
  if s then
    M.select(index_of(s))
  else
    start(false)
  end
end

function M.toggle()
  local here = window.here()
  if here and (window.layout() == 'float' or window.focused()) then
    window.hide()
    return
  end
  if not here then window.hide() end
  M.focus()
end

---@param name? agent.Layout
function M.layout(name)
  name = name or (window.layout() == 'float' and 'right' or 'float')
  if not config.options.size[name] then
    return report('unknown layout: ' .. tostring(name))
  end
  local s, here, focused = current(), window.here(), window.focused()
  window.set_layout(name)
  if s and here and focused then
    focus(s)
  elseif s and here then
    window.show(s, false)
    window.render()
  else
    vim.notify('Agent layout: ' .. name)
  end
end

---@return { total: integer, working: integer, unread: integer }
function M.status()
  local status = { total = #sessions, working = 0, unread = 0 }
  for _, s in ipairs(sessions) do
    if s.unread then
      status.unread = status.unread + 1
    elseif alive(s) and s.working then
      status.working = status.working + 1
    end
  end
  return status
end

function M.close()
  local s = selected()
  if not s then return report('no sessions') end
  if
    not alive(s)
    or vim.fn.confirm(
        ('End %s? Unsent input will be lost.'):format(describe(s)),
        '&Yes\n&No',
        2
      )
      == 1
  then
    remove_session(s)
  end
end

local delivery = require('agent.delivery').new({
  alive = alive,
  index = index_of,
  describe = describe,
  report = report,
  select = M.select,
  wait = wait,
  with_session = with_session,
})

function M.pick_files()
  local s = target()
  local cwd = default_directory()
  if s and s.project == project_for(cwd) then cwd = s.cwd end
  cancel_file_pick()
  local _, cancel = pick.files(cwd, function(path)
    delivery.send(function(folder, tool)
      return tools.reference(tool, folder, path) .. ' '
    end, {}, { session = s, cwd = cwd, focus = true, path = path })
  end, function()
    return not s or alive(s)
  end)
  sessions_.set_file_pick(cancel)
end

function M.pick_words()
  local s = selected()
  if not s or not alive(s) then return report('no running session') end
  local shown = pick.words(s.buf, function(text)
    return delivery.send(text, {}, { session = s, focus = true })
  end)
  return shown or report('no words in agent output')
end

for name, fn in
  pairs(require('agent.send').new({
    report = report,
    send = delivery.send,
    default_directory = default_directory,
  }))
do
  M[name] = fn
end

context = require('agent.context').new({
  target = target,
  alive = alive,
  index = index_of,
  state = state,
  describe = describe,
  report = report,
  default_directory = default_directory,
  project_for = project_for,
  ordered_sessions = ordered_sessions,
  with_session = with_session,
  paste = delivery.paste,
})
M.draft, M.context = context.draft, context.context

---@param action string
---@return string[]
function M.complete_indexes(action)
  if action == 'select' then
    return vim.tbl_map(tostring, vim.tbl_keys(sessions))
  end
  return context.indexes(action)
end

return M
