local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'mini.nvim' }, function()
  require('mini.splitjoin').setup({ mappings = { toggle = '' } })
end)

---@return boolean
local function on_brackets()
  local line, col = vim.api.nvim_get_current_line(), vim.fn.col('.')
  if line:find('^[%(%)%[%]{}]', col) then return true end
  for _, pair in ipairs({ '%b()', '%b[]', '%b{}' }) do
    local first, last = line:find(pair)
    while first do
      if first <= col and col <= last then return true end
      first, last = line:find(pair, last + 1)
    end
  end
  return false
end

local function split_or_join()
  load()
  if on_brackets() and require('mini.splitjoin').toggle() then return end
  vim.cmd.normal({ 'J', bang = true })
end

util.map('n', 'J', function()
  if vim.v.count > 0 then return 'J' end
  vim.o.operatorfunc = split_or_join
  return 'g@ '
end, 'Split or join arguments, or join lines', { expr = true })
util.map('x', 'J', function()
  local one_line = vim.fn.line('v') == vim.fn.line('.')
  return one_line and '<Esc><Cmd>normal J<CR>' or 'J'
end, 'Split or join arguments, or join lines', { expr = true })
