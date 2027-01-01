local util = require('devastion.utils')

local group = util.group('hex')

---@param path string
---@return string
local function stamp(path)
  local stat = vim.uv.fs_stat(path)
  return stat
      and ('%d %d.%d'):format(stat.size, stat.mtime.sec, stat.mtime.nsec)
    or 'missing'
end

---@param input string
---@param args string[]
---@return string
local function xxd(input, args)
  local command = vim.list_extend({ 'xxd' }, args)
  return vim.system(command, { stdin = input }):wait().stdout or ''
end

---@param text string
---@return string[]
local function rows(text)
  return vim.tbl_map(function(line)
    return ((line .. '  '):match('^(.-)  '):gsub('%s', ''):lower())
  end, vim.split(text, '\n', { trimempty = true }))
end

---@param buf integer
---@param bytes string
local function show(buf, bytes)
  local lines = vim.split(xxd(bytes, {}), '\n', { trimempty = true })
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modified = false
end

vim.api.nvim_create_autocmd('BufReadCmd', {
  group = group,
  pattern = 'hex://*',
  desc = 'Show the bytes of a file',
  callback = function(ev)
    local undolevels = vim.bo[ev.buf].undolevels
    vim.bo[ev.buf].undolevels = -1
    local path = ev.match:sub(#'hex://' + 1)
    vim.b[ev.buf].hex_stamp = stamp(path)
    show(ev.buf, vim.fn.readblob(path))
    vim.bo[ev.buf].undolevels = undolevels
    vim.bo[ev.buf].buftype = 'acwrite'
    vim.bo[ev.buf].bufhidden = 'wipe'
    vim.bo[ev.buf].filetype = 'xxd'
    vim.b[ev.buf].hex = true
  end,
})
vim.api.nvim_create_autocmd('BufWriteCmd', {
  group = group,
  pattern = 'hex://*',
  desc = 'Write the bytes of a hex view',
  callback = function(ev)
    assert(vim.b[ev.buf].hex, 'Not a hex view')
    local path = ev.match:sub(#'hex://' + 1)
    if vim.v.cmdbang == 0 and stamp(path) ~= vim.b[ev.buf].hex_stamp then
      error('Not written: the file changed on disk (:w! overwrites it)', 0)
    end
    local dump =
      table.concat(vim.api.nvim_buf_get_lines(ev.buf, 0, -1, false), '\n')
    local bytes = xxd(dump .. '\n', { '-r' })
    local wanted, found = rows(dump), rows(xxd(bytes, {}))
    for index = 1, math.max(#wanted, #found) do
      if wanted[index] ~= found[index] then
        error(('Not written: row %d is not valid'):format(index), 0)
      end
    end
    local file = assert(io.open(path, 'wb'))
    assert(file:write(bytes))
    assert(file:close())
    vim.b[ev.buf].hex_stamp = stamp(path)
    local view = vim.fn.winsaveview()
    show(ev.buf, bytes)
    vim.fn.winrestview(view)
  end,
})

vim.api.nvim_create_user_command('Hex', function()
  if vim.bo.modified then
    util.warn('Save the buffer first')
    return
  end
  local name = vim.api.nvim_buf_get_name(0)
  if not vim.b.hex and vim.fn.filereadable(name) == 0 then
    util.warn('Not a file')
    return
  end
  if require('devastion.utils.secret').is_secret(0) then
    util.warn('Secret files have no hex view')
    return
  end
  local target = vim.b.hex and name:sub(#'hex://' + 1) or 'hex://' .. name
  vim.cmd.edit({ args = { target }, magic = { file = false } })
end, { desc = 'Toggle the hex view' })
