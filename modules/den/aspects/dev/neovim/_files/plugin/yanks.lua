local toggle = require('devastion.utils.toggle')
local util = require('devastion.utils')

local warn = util.warn

---@class devastion.Yank
---@field regcontents string
---@field regtype string

---@class devastion.Put
---@field buf integer
---@field change integer
---@field key 'p'|'P'
---@field count integer
---@field visual boolean
---@field entry? devastion.Yank

local path = vim.fn.stdpath('state') .. '/yanks.mpack'
local scratch = 'z'
local limit = 100
local entries ---@type devastion.Yank[]?
local fresh = {} ---@type devastion.Yank[]
local put ---@type devastion.Put?

---@return devastion.Yank[]
local function read()
  if not vim.uv.fs_stat(path) then return {} end
  return vim.mpack.decode(vim.fn.readblob(path))
end

---@param list devastion.Yank[]
local function write(list)
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  local new = ('%s.%d'):format(path, vim.fn.getpid())
  local file = assert(vim.uv.fs_open(new, 'w', 384))
  local data = vim.mpack.encode(list)
  assert(vim.uv.fs_write(file, data) == #data, 'Cannot write the yank history')
  assert(vim.uv.fs_close(file))
  assert(vim.uv.fs_rename(new, path))
end

---@param a devastion.Yank
---@param b devastion.Yank
---@return boolean
local function same(a, b)
  return a.regcontents == b.regcontents and a.regtype == b.regtype
end

---@param list devastion.Yank[]
---@param entry devastion.Yank
local function push(list, entry)
  for index = #list, 1, -1 do
    if same(list[index], entry) then table.remove(list, index) end
  end
  table.insert(list, 1, entry)
  list[limit + 1] = nil
end

---@param event vim.v.event
---@return devastion.Yank
local function entry_of(event)
  local text = table.concat(event.regcontents --[[@as string[] ]], '\n')
  if event.regtype == 'V' then text = text .. '\n' end
  return { regcontents = text, regtype = event.regtype }
end

---@return devastion.Yank[]
local function all()
  if not entries then
    local ok, list = pcall(read)
    if not ok then warn('Cannot read the yank history: ' .. list) end
    entries = ok and list or {}
  end
  return entries
end

local function save()
  if #fresh == 0 then return end
  local ok, list = pcall(read)
  if not ok or type(list) ~= 'table' then list = {} end
  for index = #fresh, 1, -1 do
    push(list, fresh[index])
  end
  write(list)
  fresh = {}
end

local group = util.group('yanks')
vim.api.nvim_create_autocmd('TextYankPost', {
  group = group,
  desc = 'Add to the yank history',
  callback = function()
    local event = vim.v.event
    if
      event.operator ~= 'y'
      or event.regname:find('^%u$')
      or vim.g.yank_history == false
      or vim.bo.buftype ~= ''
      or require('devastion.utils.secret').is_secret(0)
    then
      return
    end
    local entry = entry_of(event)
    local size = #entry.regcontents
    if size == 0 or size >= 256 * 1024 then return end
    push(fresh, entry)
    push(all(), entry)
  end,
})
vim.api.nvim_create_autocmd('TextPutPost', {
  group = group,
  desc = 'Remember the last put',
  callback = function()
    local event = vim.v.event
    if event.regname == '_' or vim.fn.mode():find('[iR]') then return end
    local latest = all()[1]
    put = {
      buf = vim.api.nvim_get_current_buf(),
      change = vim.fn.undotree().seq_cur,
      key = event.operator,
      count = vim.v.count1,
      visual = event.visual,
      entry = latest and same(latest, entry_of(event)) and latest or nil,
    }
  end,
})
vim.api.nvim_create_autocmd('VimLeavePre', {
  group = group,
  desc = 'Save the yank history',
  callback = save,
})

---@param entry devastion.Yank
---@param key 'p'|'P'
---@param count integer
---@param visual? boolean
local function place(entry, key, count, visual)
  local saved = vim.fn.getreginfo(scratch)
  vim.fn.setreg(scratch, entry.regcontents, entry.regtype)
  local keys = ('%s"%s%d%s'):format(visual and 'gv' or '', scratch, count, key)
  local ok, err = pcall(vim.cmd.normal, { keys, bang = true })
  vim.fn.setreg(scratch, saved)
  if not ok then return warn(err) end
  put = {
    buf = vim.api.nvim_get_current_buf(),
    change = vim.fn.undotree().seq_cur,
    key = key,
    count = count,
    visual = visual or false,
    entry = entry,
  }
end

---@param direction integer
local function cycle(direction)
  local last = put
  if
    not last
    or last.buf ~= vim.api.nvim_get_current_buf()
    or last.change ~= vim.fn.undotree().seq_cur
  then
    return warn('The last change was not a put')
  end
  local position = 0
  for index, entry in ipairs(all()) do
    if last.entry and same(entry, last.entry) then position = index end
  end
  local entry = all()[position + direction]
  if not entry then
    return warn(direction > 0 and 'No older yank' or 'No newer yank')
  end
  vim.cmd('silent normal! u')
  place(entry, last.key, last.count, last.visual)
end

util.map('n', '[y', function()
  cycle(1)
end, 'Replace with an older yank')
util.map('n', ']y', function()
  cycle(-1)
end, 'Replace with a newer yank')

for lhs, key in pairs({ ['<leader>yp'] = 'p', ['<leader>yP'] = 'P' }) do
  util.map('n', lhs, function()
    vim.ui.select(all(), {
      prompt = 'Yanks: ',
      format_item = function(entry)
        return (vim.trim(entry.regcontents):gsub('%s*\n%s*', ' ↵ '))
      end,
    }, function(entry)
      if entry then place(entry, key, 1) end
    end)
  end, key == 'p' and 'Pick a yank, put after' or 'Pick a yank, put before')
end
util.map('n', '<leader>yl', function()
  local entry = all()[vim.v.count1]
  if not entry then return warn('No such yank') end
  place(entry, 'p', 1)
end, 'Put the latest yank (count: older)')

vim.api.nvim_create_user_command('YanksClear', function()
  entries, fresh = {}, {}
  write({})
end, { desc = 'Clear the yank history' })
toggle.map('Y', 'yank history', toggle.flag('g', 'yank_history'))
