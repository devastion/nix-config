local M = {}

local MAX_VISITED = 10000
local MAX_RECORD_BYTES = 128 * 1024
local FILE_TIMEOUT = 10000

---@param on_choice fun(name: string)
function M.tool(on_choice)
  local names = require('agent.tools').installed()
  if #names == 0 then
    vim.notify('No agent is installed', vim.log.levels.WARN)
    return
  end
  local answered = false
  vim.ui.select(names, { prompt = 'Agent:' }, function(name)
    if answered or not name then return end
    answered = true
    on_choice(name)
  end)
end

local function visible(path)
  return not vim.fs.basename(path):match('^%.')
end

local function truncated()
  vim.notify(
    ('file list stopped after %d entries'):format(MAX_VISITED),
    vim.log.levels.WARN
  )
end

local function walk(cwd)
  local files = {}
  local visited = 0
  for path, kind in vim.fs.dir(cwd, { depth = 8, skip = visible, plain = true }) do
    visited = visited + 1
    if visited > MAX_VISITED then
      truncated()
      break
    end
    if kind == 'file' and visible(path) and not path:find('%c') then
      files[#files + 1] = path
    end
  end
  return files
end

local function show(cwd, files, send, valid)
  if #files == 0 then
    vim.notify('no files found in agent directory', vim.log.levels.WARN)
    return
  end
  table.sort(files)
  local responded = false
  vim.ui.select(files, { prompt = 'Agent file:' }, function(path)
    if responded then return end
    responded = true
    if path and valid() and vim.tbl_contains(files, path) then
      send(vim.fs.joinpath(cwd, path), valid)
    end
  end)
end

---@param cwd string
---@param send fun(path: string, valid: fun(): boolean)
---@param is_current? fun(): boolean
---@return true started
---@return fun() cancel
function M.files(cwd, send, is_current)
  local files, partial, dropping = {}, '', false
  local process, finished, cancelled, exited
  local function valid()
    return not cancelled and (not is_current or is_current())
  end
  local function stop()
    if not process then return end
    local running = process
    process = nil
    running:close()
  end
  local function finish(status, stop_process)
    if finished or cancelled then return end
    finished, partial = true, ''
    vim.schedule(function()
      if stop_process then stop() end
      local listed = files
      files = {}
      if not valid() then return end
      if status == 'timeout' then
        vim.notify('git file discovery timed out', vim.log.levels.WARN)
        return
      elseif status == 'truncated' then
        truncated()
      elseif status == 'outside_git' then
        listed = walk(cwd)
      elseif status == 'failed' then
        vim.notify('git could not list files', vim.log.levels.WARN)
        return
      end
      if valid() then show(cwd, listed, send, valid) end
    end)
  end
  local function stdout(err, chunk)
    if finished or cancelled then return end
    if err then return finish('failed', true) end
    if not chunk then return end
    local start = 1
    while start <= #chunk do
      local ending = chunk:find('\0', start, true)
      local last = ending and ending - 1 or #chunk
      if not dropping then
        if #partial + last - start + 1 <= MAX_RECORD_BYTES then
          partial = partial .. chunk:sub(start, last)
        else
          partial, dropping = '', true
        end
      end
      if not ending then break end
      if
        partial ~= ''
        and not partial:find('%c')
        and not ('/' .. partial):find('/%.')
      then
        if #files == MAX_VISITED then return finish('truncated', true) end
        files[#files + 1] = partial
      end
      partial, dropping, start = '', false, ending + 1
    end
  end
  local started, job = pcall(
    vim.system,
    {
      'git',
      '-C',
      cwd,
      'ls-files',
      '--cached',
      '--others',
      '--exclude-standard',
      '-z',
    },
    { stdout = stdout, env = { LC_ALL = 'C' }, timeout = FILE_TIMEOUT },
    function(result)
      exited, process = true, nil
      if result.code == 124 then
        finish('timeout')
      elseif (result.signal or 0) ~= 0 then
        finish('failed')
      elseif result.code == 0 then
        finish('done')
      elseif
        (result.stderr or ''):match('^fatal: not a git repository %(or any ')
      then
        finish('outside_git')
      else
        finish('failed')
      end
    end
  )
  if not started then
    finish('failed')
  elseif not exited then
    process = job
  end
  return true,
    function()
      cancelled, files, partial = true, {}, ''
      stop()
    end
end

function M.words(buf, send)
  local count = vim.api.nvim_buf_line_count(buf)
  local lines =
    vim.api.nvim_buf_get_lines(buf, math.max(0, count - 2000), -1, false)
  local seen, words = {}, {}
  for i = #lines, 1, -1 do
    for word in lines[i]:gmatch('[%w_][%w_%-%./:@]*[%w_]') do
      if not seen[word] then
        words[#words + 1], seen[word] = word, true
      end
    end
  end
  if #words == 0 then return false end
  vim.ui.select(words, { prompt = 'Agent output word:' }, function(word)
    if word then send(word .. ' ', { buf }) end
  end)
  return true
end

return M
