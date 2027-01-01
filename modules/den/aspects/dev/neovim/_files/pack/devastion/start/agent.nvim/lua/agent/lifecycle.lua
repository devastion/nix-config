local pick = require('agent.pick')
local tools = require('agent.tools')

local lifecycle = {}

---@param message string
---@return false
function lifecycle.report(message)
  vim.notify('Agent: ' .. message, vim.log.levels.WARN)
  return false
end

local report = lifecycle.report

---@class agent.LifecycleHost
---@field settle fun(): { interval: integer, quiet: integer, timeout: integer }
---@field activity fun(): { interval: integer, quiet: integer, busy: integer }
---@field refresh fun()
---@field keys fun(): table<string, { [1]: string, [2]: fun(), [3]: string }>

---@param host agent.LifecycleHost
---@return table
function lifecycle.new(host)
  local registry = require('agent.sessions').new()
  local sessions, current, index_of =
    registry.list, registry.current, registry.index
  local cancel_files ---@type fun()?
  local last_tool ---@type string?

  ---@param s? agent.Session
  ---@return boolean
  local function alive(s)
    return s ~= nil and s.running and vim.api.nvim_buf_is_valid(s.buf)
  end

  ---@param s agent.Session
  ---@return string
  local function state(s)
    if s.exit_code then return 'exited ' .. s.exit_code end
    if not alive(s) then return 'stopped' end
    if not s.settled then return 'starting' end
    if s.unread then return 'unread' end
    return s.working and 'working' or 'idle'
  end

  ---@param s agent.Session
  ---@return string
  local function title(s)
    local path = vim.fn.strtrans(vim.fn.fnamemodify(s.cwd, ':~'))
    return table.concat({ s.tool.name, s.label or path }, ' · ')
  end

  ---@param s? agent.Session
  ---@return string
  local function describe(s)
    if not s then return 'new agent' end
    local index = index_of(s)
    return (index and index .. ': ' or 'closed: ') .. title(s)
  end

  local window = require('agent.window').new({
    current = current,
    index = index_of,
    list = sessions,
    state = state,
    report = report,
    refresh = host.refresh,
  })
  local function cancel_file_pick()
    if cancel_files then cancel_files() end
    cancel_files = nil
  end

  ---@return string
  local function default_directory()
    local s = current()
    if s and vim.api.nvim_get_current_buf() == s.buf then return s.cwd end
    local file = vim.api.nvim_buf_get_name(0)
    local here = vim.bo.buftype == '' and file ~= '' and file
    return here and vim.fs.root(here, '.git')
      or vim.fs.root(vim.fn.getcwd(), '.git')
      or vim.fn.getcwd()
  end

  ---@param path string
  ---@return string?
  local function directory(path)
    path = vim.fs.abspath(path)
    if vim.fn.isdirectory(path) == 1 then return vim.uv.fs_realpath(path) end
    report('not a directory: ' .. path)
  end

  ---@param cwd? string
  ---@return string
  local function project_for(cwd)
    cwd = cwd or default_directory()
    cwd = vim.uv.fs_realpath(cwd) or cwd
    return vim.fs.root(cwd, '.git') or cwd
  end

  ---@param project string
  ---@param filter fun(s: agent.Session): boolean
  ---@return agent.Session[]
  local function ordered_sessions(project, filter)
    local matches, others = {}, {}
    for _, s in ipairs(sessions) do
      if filter(s) then
        table.insert(s.project == project and matches or others, s)
      end
    end
    return vim.list_extend(matches, others)
  end

  ---@param project? string
  ---@return agent.Session?
  local function target(project)
    project = project or project_for()
    local function own(s)
      return alive(s) and s.project == project
    end
    local function serves(s)
      return alive(s) and s.serves[project] == true
    end
    local s = current()
    if s and own(s) then return s end
    return registry.last(own) or registry.last(serves)
  end

  ---@return agent.Session?
  local function selected()
    return not window.here() and target() or current()
  end

  ---@param s agent.Session
  local function remove_session(s)
    local selected = s == current()
    if not registry.remove(s) then return end
    if selected then cancel_file_pick() end
    s.running, s.queue = false, {}
    if window.visible() then
      if current() then
        window.show(current(), false)
        window.render()
      else
        window.hide()
      end
    end
    host.refresh()
    vim.fn.jobstop(s.job)
    if vim.api.nvim_buf_is_valid(s.buf) then
      vim.api.nvim_buf_delete(s.buf, { force = true })
    end
  end

  ---@param s agent.Session
  local function focus(s)
    window.show(s)
    window.render()
    if alive(s) then vim.cmd.startinsert() end
  end

  ---@param s agent.Session
  ---@param run fun()
  ---@param menu? boolean
  ---@return boolean
  local function wait(s, run, menu)
    if s.menu then
      return report(
        describe(s) .. ' opens a menu first; try again when it is ready'
      )
    end
    if menu and #s.queue > 0 then
      return report('text is waiting to be pasted; try again after that')
    end
    s.menu = menu == true
    s.queue[#s.queue + 1] = run
    return true
  end

  ---@param s agent.Session
  ---@param message string
  local function attention(s, message)
    if s.unread or window.shows(s) then return end
    s.unread = true
    window.render()
    vim.notify(('Agent %s %s'):format(describe(s), message))
  end

  ---@param s agent.Session
  local function track(s)
    local activity = host.activity()
    local polling = false
    local function poll()
      polling = false
      if not alive(s) then return end
      if window.shows(s) then
        s.unseen = nil
      else
        s.unseen = s.unseen or s.changed
      end
      local quiet = vim.uv.now() - s.changed >= activity.quiet
      local working = not quiet and s.changed - s.began >= activity.busy
      local finished = quiet
        and s.unseen
        and s.changed - s.unseen >= activity.busy
      if quiet then
        s.began, s.unseen = nil, nil
      else
        polling = true
        vim.defer_fn(poll, activity.interval)
      end
      if working ~= s.working then
        s.working = working
        window.render()
      end
      if finished then attention(s, 'is waiting for you') end
    end
    vim.api.nvim_buf_attach(s.buf, false, {
      on_lines = function()
        if not alive(s) then return true end
        s.changed = vim.uv.now()
        s.began = s.began or s.changed
        if polling then return end
        polling = true
        vim.defer_fn(poll, activity.interval)
      end,
    })
  end

  ---@param sequence string
  ---@return string?
  local function notification(sequence)
    local text = sequence:match('^\27%]9;(.*)$')
    if text then return not text:match('^%d+%f[;%z]') and text or nil end
    text = sequence:match('^\27%]777;notify;(.*)$')
    if text then return (text:gsub(';', ': ', 1)) end
    return sequence:match('^\27%]99;') and 'is waiting for you' or nil
  end

  ---@param s agent.Session
  local function listen(s)
    vim.api.nvim_create_autocmd('TermRequest', {
      group = vim.api.nvim_create_augroup('agent.session', { clear = false }),
      buf = s.buf,
      desc = 'Notice notifications from the agent',
      callback = function(ev)
        local text = notification(ev.data.sequence)
        if not text then return end
        text = vim.fn.strcharpart(vim.fn.strtrans(text), 0, 200)
        vim.schedule(function()
          if alive(s) then attention(s, '· ' .. text) end
        end)
      end,
    })
  end

  ---@param s agent.Session
  local function watch(s)
    local settle = host.settle()
    local started = vim.uv.now()
    local screen, changed = nil, started ---@type string?, integer
    local function poll()
      if not alive(s) then return end
      local now = vim.uv.now()
      local lines = vim.api.nvim_buf_get_lines(s.buf, 0, -1, false)
      local text = table.concat(lines, '\n')
      if text ~= screen then
        screen, changed = text, now
      end
      local late = now - started >= settle.timeout
      local quiet = text:find('%S') and now - changed >= settle.quiet
      if not late and not quiet then
        vim.defer_fn(poll, settle.interval)
        return
      end
      local queue = s.queue
      s.settled, s.queue, s.menu = true, {}, false
      track(s)
      window.render()
      if #queue == 0 then return end
      if not quiet then report('the agent did not settle; sending anyway') end
      vim.iter(queue):each(vim.schedule)
    end
    poll()
  end

  ---@param s agent.Session
  ---@param code integer
  local function exited(s, code)
    if not s.running then return end
    s.running, s.exit_code = false, code
    if #s.queue > 0 then
      s.queue = {}
      report(describe(s) .. ' ended before the waiting text was pasted')
    end
    if s == current() then cancel_file_pick() end
    if code == 0 or not vim.api.nvim_buf_is_valid(s.buf) then
      remove_session(s)
      return
    end
    window.render()
    report(('%s exited with code %d'):format(describe(s), code))
  end

  ---@class agent.Launch
  ---@field tool agent.Tool
  ---@field cwd string
  ---@field command string[]
  ---@field kind? string
  ---@field menu? fun(s: agent.Session)
  ---@field started? fun(s: agent.Session)
  ---@field focus? boolean

  ---@param launch agent.Launch
  ---@return boolean
  local function start_session(launch)
    local previous = vim.api.nvim_get_current_win()
    local old = window.visible() and current() or nil
    local buf = vim.api.nvim_create_buf(false, true)
    ---@type agent.Session
    local s = {
      buf = buf,
      job = 0,
      cwd = launch.cwd,
      project = project_for(launch.cwd),
      tool = launch.tool,
      kind = launch.kind or 'new',
      running = false,
      settled = false,
      queue = {},
      menu = false,
      serves = {},
      used = 0,
      working = false,
      unread = false,
    }
    vim.bo[buf].filetype = 'agent'
    window.show(s)
    local ok, job = pcall(vim.fn.jobstart, launch.command, {
      term = true,
      cwd = launch.cwd,
      on_exit = function(_, code)
        vim.schedule(function()
          exited(s, code)
        end)
      end,
    })
    if not ok or job <= 0 then
      if old then
        window.show(old, false)
      else
        window.hide()
      end
      vim.api.nvim_buf_delete(buf, { force = true })
      if vim.api.nvim_win_is_valid(previous) then
        vim.api.nvim_set_current_win(previous)
      end
      return report('failed to start ' .. launch.tool.name)
    end
    s.job, s.running = job, true
    cancel_file_pick()
    registry.add(s)
    last_tool = launch.tool.name
    for lhs, item in pairs(host.keys()) do
      vim.keymap.set(item[1], lhs, function()
        item[2]()
      end, { desc = item[3], silent = true, buf = buf })
    end
    if launch.menu then
      wait(s, function()
        launch.menu(s)
      end, true)
    end
    listen(s)
    if launch.focus ~= false then
      focus(s)
    elseif window.layout() == 'float' then
      window.hide()
    else
      window.render()
      window.leave()
    end
    watch(s)
    if launch.started then launch.started(s) end
    return true
  end

  ---@param ask boolean
  ---@param run fun(tool: agent.Tool)
  local function choose(ask, run)
    if not ask and last_tool and vim.fn.executable(last_tool) == 1 then
      run(tools.get(last_tool))
      return
    end
    pick.tool(function(name)
      run(tools.get(name))
    end)
  end

  ---@param ask boolean
  ---@param cwd? string
  ---@param started? fun(s: agent.Session)
  ---@param focused? boolean
  local function start(ask, cwd, started, focused)
    local folder = directory(cwd or default_directory())
    if not folder then return end
    choose(ask, function(tool)
      start_session({
        tool = tool,
        cwd = folder,
        command = tools.command(tool),
        started = started,
        focus = focused,
      })
    end)
  end

  ---@param run fun(s: agent.Session): boolean?
  ---@param opts? { session?: agent.Session, cwd?: string, focus?: boolean }
  ---@return boolean
  local function with_session(run, opts)
    opts = opts or {}
    if opts.session then
      if alive(opts.session) then return run(opts.session) == true end
      return report('session is no longer available')
    end
    local cwd = opts.cwd or default_directory()
    local project = project_for(cwd)
    local s = target(project)
    if s then return run(s) == true end
    local others = ordered_sessions(project, alive)
    if #others == 0 then
      start(false, cwd, run, opts.focus)
      return true
    end
    local name = vim.fn.strtrans(vim.fn.fnamemodify(project, ':~'))
    local choices = { { label = 'New agent in ' .. name } }
    for _, other in ipairs(others) do
      choices[#choices + 1] = { label = describe(other), session = other }
    end
    vim.ui.select(choices, {
      prompt = 'No agent runs in this project. Send to:',
      format_item = function(choice)
        return choice.label
      end,
    }, function(choice)
      if not choice then return end
      if not choice.session then return start(false, cwd, run, opts.focus) end
      if not alive(choice.session) then
        return report('session is no longer available')
      end
      choice.session.serves[project] = true
      run(choice.session)
    end)
    return true
  end

  ---@param s agent.Session
  ---@param text string
  local function type_keys(s, text)
    if current() ~= s then
      report(
        ('session changed; type %s yourself'):format(vim.fn.keytrans(text))
      )
      return
    end
    local ok, sent = pcall(vim.fn.chansend, s.job, text)
    if not ok or sent ~= #text then
      report('failed to send input')
      return
    end
    focus(s)
  end

  return {
    registry = registry,
    sessions = sessions,
    current = current,
    index = index_of,
    alive = alive,
    state = state,
    describe = describe,
    window = window,
    cancel_file_pick = cancel_file_pick,
    ---@param cancel? fun()
    set_file_pick = function(cancel)
      cancel_files = cancel
    end,
    default_directory = default_directory,
    directory = directory,
    project_for = project_for,
    target = target,
    selected = selected,
    ordered_sessions = ordered_sessions,
    remove_session = remove_session,
    focus = focus,
    wait = wait,
    start_session = start_session,
    choose = choose,
    start = start,
    with_session = with_session,
    type_keys = type_keys,
  }
end

return lifecycle
