local support = require('support')

local bin = support.folder() .. '/stub'
support.write(bin, '#!/bin/sh\nsleep 0.2\necho "ready $*"\nexec cat')
vim.uv.fs_chmod(bin, tonumber('755', 8))

local config = require('agent.config')
local secrets = {} ---@type table<string, true>
config.setup({
  is_secret = function(source)
    local name = type(source) == 'string' and source
      or vim.api.nvim_buf_get_name(source)
    return secrets[name] == true
  end,
  tools = {
    agy = false,
    claude = false,
    codex = false,
    pi = false,
    [bin] = {
      name = bin,
      continue = {},
      resume = {},
      session = {},
      quote = function(path)
        return '@' .. path
      end,
    },
  },
})
local agent = require('agent')
agent.settle = { interval = 10, quiet = 100, timeout = 3000 }
agent.activity = { interval = 10, quiet = 150, busy = 100 }

---@param name string
---@return string
local function project(name)
  local folder = vim.fs.joinpath(support.folder(), name)
  vim.fn.mkdir(folder .. '/.git', 'p')
  support.write(folder .. '/' .. name .. '.lua', 'local x = 1')
  return folder
end

---@param folder string
local function edit(folder)
  vim.cmd.edit(vim.fs.joinpath(folder, vim.fs.basename(folder) .. '.lua'))
end

---@return integer[]
local function terminals()
  return vim.tbl_filter(function(buf)
    return vim.bo[buf].buftype == 'terminal'
  end, vim.api.nvim_list_bufs())
end

---@param buf integer
---@return string
local function text(buf)
  return table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '')
end

---@param buf integer
---@param wanted string
local function shows(buf, wanted)
  support.eventually(function()
    return text(buf):find(wanted, 1, true)
  end, wanted)
end

---@param folder string
---@return integer
local function launch(folder)
  local before = terminals()
  support.answers = { bin }
  agent.new(folder)
  for _, buf in ipairs(terminals()) do
    if not vim.list_contains(before, buf) then
      shows(buf, 'ready')
      return buf
    end
  end
  error('no agent started')
end

---@param win integer
---@return boolean
local function is_float(win)
  return vim.api.nvim_win_get_config(win).relative ~= ''
end

describe('agent', function()
  local confirm = vim.fn.confirm

  before_each(function()
    support.reset()
    secrets = {}
    vim.fn.confirm = function()
      return 1
    end
  end)

  after_each(function()
    agent.draft('discard')
    while agent.status().total > 0 do
      agent.close()
    end
    agent.layout('float')
    vim.fn.confirm = confirm
    vim.cmd('silent! only')
    vim.cmd('silent! %bwipeout!')
  end)

  it('sends to the session of the source project', function()
    local a, b = project('a'), project('b')
    local first, second = launch(a), launch(b)
    agent.hide()
    edit(a)
    agent.send_file({ focus = false })
    shows(first, '@a.lua')
    assert.is_nil(text(second):find('@', 1, true))
  end)

  it('asks before using the session of another project', function()
    local a, b = project('a'), project('b')
    local buf = launch(a)
    agent.hide()
    edit(b)
    support.reset()
    agent.send_file({ focus = false })
    assert.equal(1, #support.questions)
    assert.is_nil(text(buf):find('b.lua', 1, true))

    support.answers = { '1: ' }
    agent.send_file({ focus = false })
    shows(buf, 'b.lua')

    agent.send_file({ focus = false })
    assert.equal(2, #support.questions)
  end)

  it('prefers the own session over one that only serves the project', function()
    local a, b = project('a'), project('b')
    local first = launch(a)
    agent.hide()
    edit(b)
    support.answers = { '1: ' }
    agent.send_file({ focus = false })
    shows(first, 'b.lua')
    local second = launch(b)
    agent.select(1)
    agent.hide()
    edit(b)
    agent.send_file({ focus = false })
    shows(second, '@b.lua')
  end)

  it('pastes queued text although its source was edited', function()
    edit(project('a'))
    support.answers = { bin }
    agent.send_lines(1, 1, { focus = false })
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'edited' })
    shows(terminals()[1], 'local x = 1')
  end)

  it('keeps the focus when a send without focus starts an agent', function()
    for _, layout in ipairs({ 'float', 'right' }) do
      agent.layout(layout)
      edit(project(layout))
      local win = vim.api.nvim_get_current_win()
      support.answers = { bin, bin }
      if agent.status().total > 0 then support.answers = { 'New agent in' } end
      agent.send_file({ focus = false })
      assert.equal(win, vim.api.nvim_get_current_win())
    end
  end)

  it('is read again when its tab is entered', function()
    local buf = launch(project('a'))
    vim.cmd.tabnew()
    vim.api.nvim_chan_send(vim.bo[buf].channel, '\27]9;done\7\n')
    support.eventually(function()
      return agent.status().unread == 1
    end, 'unread')
    vim.cmd.tabprevious()
    assert.equal(0, agent.status().unread)
    vim.cmd('silent! tabonly')
  end)

  it('keeps the draft open when another session ends', function()
    launch(project('a'))
    agent.layout('right')
    local second = launch(project('b'))
    agent.draft('open')
    local draft = vim.api.nvim_get_current_win()
    vim.api.nvim_chan_send(vim.bo[second].channel, '\4')
    support.eventually(function()
      return agent.status().total == 1
    end, 'session end')
    assert.equal(draft, vim.api.nvim_get_current_win())
  end)

  it('starts an agent in the project when asked to', function()
    local a, b = project('a'), project('b')
    launch(a)
    agent.hide()
    edit(b)
    support.answers = { 'New agent in' }
    agent.send_file({ focus = false })
    assert.equal(2, agent.status().total)
    support.eventually(function()
      return vim.iter(terminals()):any(function(buf)
        return text(buf):find('@b.lua', 1, true) ~= nil
      end)
    end, 'text in the new agent')
  end)

  it('pastes everything that was sent while starting, in order', function()
    local a = project('a')
    edit(a)
    support.answers = { bin }
    agent.send_file({ focus = false })
    agent.hide()
    vim.cmd.edit(a .. '/second.lua')
    agent.send_file({ focus = false })
    local buf = terminals()[1]
    shows(buf, '@second.lua')
    local found = text(buf)
    assert.is_true(
      found:find('@a.lua', 1, true) < found:find('@second', 1, true)
    )
  end)

  it('asks before sending a secret, once per send', function()
    local a = project('a')
    local buf = launch(a)
    agent.hide()
    edit(a)
    secrets[vim.api.nvim_buf_get_name(0)] = true
    support.reset()
    agent.send_file({ focus = false })
    vim.wait(100)
    assert.equal(1, #support.questions)
    assert.is_nil(text(buf):find('@', 1, true))
    support.answers = { 'Send once' }
    agent.send_file({ focus = false })
    shows(buf, '@a.lua')
  end)

  it('drops queued text when its source becomes secret', function()
    local a = project('a')
    edit(a)
    support.answers = { bin }
    agent.send_file({ focus = false })
    secrets[a .. '/a.lua'] = true
    support.eventually(function()
      return support.noticed('context became secret')
    end, 'secret notice')
    assert.is_nil(text(terminals()[1]):find('@', 1, true))
  end)

  it('opens beside the code and switches layout', function()
    local a = project('a')
    edit(a)
    local code = vim.api.nvim_get_current_win()
    local buf = launch(a)
    assert.is_true(is_float(vim.fn.bufwinid(buf)))
    agent.layout('right')
    local win = vim.fn.bufwinid(buf)
    assert.is_false(is_float(win))
    assert.equal(win, vim.api.nvim_get_current_win())
    vim.api.nvim_set_current_win(code)
    agent.toggle()
    assert.equal(win, vim.api.nvim_get_current_win())
    agent.toggle()
    assert.equal(-1, vim.fn.bufwinid(buf))
    assert.equal(code, vim.api.nvim_get_current_win())
  end)

  it('keeps the split when the draft opens', function()
    local buf = launch(project('a'))
    agent.layout('right')
    agent.draft('open')
    assert.is_true(vim.fn.bufwinid(buf) > 0)
  end)

  it('switches sessions inside the split', function()
    local first = launch(project('a'))
    agent.layout('right')
    local second = launch(project('b'))
    assert.equal(second, vim.api.nvim_get_current_buf())
    agent.prev()
    assert.equal(first, vim.api.nvim_get_current_buf())
  end)

  it('hides the split when it is the last window', function()
    local buf = launch(project('a'))
    agent.layout('right')
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if win ~= vim.api.nvim_get_current_win() then
        vim.api.nvim_win_close(win, true)
      end
    end
    agent.hide()
    assert.is_true(vim.api.nvim_get_current_buf() ~= buf)
    assert.is_false(vim.wo.winfixbuf)
    assert.equal(1, agent.status().total)
  end)

  it('marks a hidden agent that goes quiet as unread', function()
    local buf = launch(project('a'))
    vim.wait(300)
    agent.hide()
    for index = 1, 12 do
      vim.api.nvim_chan_send(vim.bo[buf].channel, index .. '\n')
      vim.wait(30)
    end
    support.eventually(function()
      return agent.status().unread == 1
    end, 'unread')
    assert.is_true(support.noticed('is waiting for you'))
    agent.toggle()
    assert.equal(0, agent.status().unread)
  end)

  it('stays read when it goes quiet in view', function()
    local buf = launch(project('a'))
    for index = 1, 12 do
      vim.api.nvim_chan_send(vim.bo[buf].channel, index .. '\n')
      vim.wait(30)
    end
    vim.wait(400)
    assert.equal(0, agent.status().unread)
  end)

  it('notices terminal notifications, but not progress', function()
    local buf = launch(project('a'))
    vim.wait(300)
    agent.hide()
    local channel = vim.bo[buf].channel
    vim.api.nvim_chan_send(channel, '\27]9;4;1;50\7\n')
    vim.wait(300)
    assert.equal(0, agent.status().unread)
    vim.api.nvim_chan_send(channel, '\27]777;notify;Stub;needs input\7\n')
    support.eventually(function()
      return support.noticed('Stub: needs input')
    end, 'notification')
    assert.equal(1, agent.status().unread)
  end)

  it('merges prompts', function()
    config.setup({ prompts = { mine = 'Look at {file}', tests = false } })
    local names = require('agent.prompts').names()
    assert.is_true(vim.list_contains(names, 'mine'))
    assert.is_true(vim.list_contains(names, 'explain'))
    assert.is_false(vim.list_contains(names, 'tests'))
    local a = project('a')
    local buf = launch(a)
    agent.hide()
    edit(a)
    vim.cmd('Agent! prompt mine')
    shows(buf, 'Look at @a.lua')
  end)

  it('rejects wrong options', function()
    for _, options in ipairs({
      { unknown = 1 },
      { layout = 'left' },
      { size = { right = 2 } },
      { size = { left = 0.5 } },
      { prompts = { explain = 1 } },
    }) do
      assert.is_false(pcall(config.setup, options))
    end
  end)

  it('highlights the draft and ignores item keys off the list', function()
    edit(project('a'))
    agent.draft('add', { kind = 'note', text = '# Heading' })
    agent.draft('open')
    local buf = vim.api.nvim_get_current_buf()
    local namespace = vim.api.nvim_get_namespaces()['agent.draft.view']
    assert.is_true(
      #vim.api.nvim_buf_get_extmarks(buf, namespace, 0, -1, {}) > 0
    )
    support.reset()
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.api.nvim_feedkeys('d', 'xt', false)
    assert.same({}, support.notices)
    vim.api.nvim_win_set_cursor(0, { 4, 0 })
    vim.api.nvim_feedkeys('d', 'xt', false)
    assert.is_true(
      vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]:find('0 items') ~= nil
    )
  end)

  it('offers the same names as the keys', function()
    local names = vim.fn.getcompletion('Agent ', 'cmdline')
    for _, name in ipairs({ 'label', 'layout', 'open', 'select' }) do
      assert.is_true(vim.list_contains(names, name))
    end
  end)
end)
