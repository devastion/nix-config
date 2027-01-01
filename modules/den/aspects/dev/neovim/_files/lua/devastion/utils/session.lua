local util = require('devastion.utils')
local warn = util.warn

local session =
  { folder = vim.fs.joinpath(vim.fn.stdpath('state'), 'sessions') }

local folder = session.folder
local restart = vim.fs.joinpath(folder, 'restart')
local stopped = false
local project ---@type string?

---@param file string
---@return string
local function first_line(file)
  local ok, lines = pcall(vim.fn.readfile, file, '', 1)
  return ok and lines[1] or ''
end

---@param from string
---@return string
local function branch_of(from)
  local git = vim.fs.find('.git', { upward = true, path = from })[1]
  if not git then return '' end
  if vim.fn.isdirectory(git) == 0 then
    local target = first_line(git):match('^gitdir: (.*)$')
    if not target then return '' end
    local parent = vim.startswith(target, '/') and '' or vim.fs.dirname(git)
    git = vim.fs.joinpath(parent, target)
  end
  return first_line(git .. '/HEAD'):match('^ref: refs/heads/(.*)$') or ''
end

---@param with_branch boolean
---@return string
function session.path(with_branch)
  local id = vim.fn.getcwd(-1, -1)
  local name = id:gsub('[\\/:]+', '%%')
  if with_branch then
    local branch = branch_of(id)
    if not vim.list_contains({ '', 'main', 'master' }, branch) then
      name = name .. '%%' .. branch:gsub('[\\/:]+', '%%')
      id = id .. '\n' .. branch
    end
  end
  local hash = vim.fn.sha256(id):sub(1, 16)
  return ('%s/%s-%s.vim'):format(folder, name:sub(-150), hash)
end

---@return boolean
function session.ready()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.wo[win].diff then
      warn('Leave diff mode before changing the session')
      return false
    end
  end
  local running = 0
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buftype == 'terminal' then
      local job = vim.bo[buf].channel
      if
        vim.bo[buf].filetype ~= 'fzf'
        and vim.fn.jobwait({ job }, 0)[1] == -1
      then
        running = running + 1
      end
    elseif vim.bo[buf].modified then
      warn('Save changed buffers before changing the session')
      return false
    end
  end
  local question = ('Running terminals that will end: %d. Continue?'):format(
    running
  )
  return running == 0 or vim.fn.confirm(question, '&Yes\n&No', 2) == 1
end

---@param file string
function session.load(file)
  vim.cmd('silent! %bwipeout!')
  vim.cmd.source({ args = { file }, magic = { file = false } })
  project = vim.fn.getcwd(-1, -1)
end

function session.save()
  if stopped or not project then return end
  local files = 0
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted then
      if require('devastion.utils.secret').is_secret(buf) then return end
      if
        vim.bo[buf].buftype == ''
        and vim.api.nvim_buf_get_name(buf) ~= ''
        and vim.bo[buf].filetype ~= 'gitcommit'
        and vim.bo[buf].filetype ~= 'gitrebase'
      then
        files = files + 1
      end
    end
  end
  if files == 0 then return end
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if
      vim.api.nvim_win_is_valid(win)
      and vim.bo[vim.api.nvim_win_get_buf(win)].buftype ~= ''
    then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end
  vim.api.nvim_set_current_dir(project)
  vim.fn.mkdir(folder, 'p')
  vim.cmd.mksession({
    args = { session.path(true) },
    bang = true,
    magic = { file = false },
  })
end

---@param target string
---@param on_new fun() called when the folder has no session
function session.switch(target, on_new)
  if not session.ready() then return end
  session.save()
  vim.api.nvim_set_current_dir(target)
  local file = session.path(true)
  if vim.uv.fs_stat(file) then return session.load(file) end
  vim.cmd('silent! %bwipeout!')
  project = vim.fn.getcwd(-1, -1)
  on_new()
end

function session.start()
  if vim.startswith(vim.v.startreason, 'restart') then
    if vim.uv.fs_stat(restart) then
      project = vim.fn.readfile(restart)[1]
      vim.fn.delete(restart)
    end
    return
  end
  local plain = not vim.g.neovide
    and vim.fn.argc() == 0
    and #vim.api.nvim_list_uis() > 0
    and vim.api.nvim_buf_get_name(0) == ''
    and vim.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { '' })
    and not vim.iter(vim.v.argv):any(function(arg)
      return arg:find('^%+') or arg:find('^%-[cS]') or arg == '-'
    end)
  if not plain then return end
  project = vim.fn.getcwd()
  local file = session.path(true)
  if vim.uv.fs_stat(file) then session.load(file) end
end

function session.finish()
  session.save()
  if
    vim.startswith(vim.v.exitreason, 'restart')
    and project
    and not stopped
  then
    vim.fn.mkdir(folder, 'p')
    vim.fn.writefile({ project }, restart)
  end
end

function session.discard()
  stopped = true
end

return session
