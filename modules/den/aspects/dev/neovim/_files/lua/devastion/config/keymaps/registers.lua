local map = require('devastion.utils').map

---@param keys string
---@return string
local function without_yank(keys)
  local default = vim.o.clipboard:find('unnamedplus') and '+' or '"'
  return (vim.v.register == default and '"_' or '') .. keys
end

---@param lines string[]
---@return boolean
local function blank(lines)
  return vim.iter(lines):all(function(line)
    return not line:find('%S')
  end)
end

map({ 'n', 'x' }, 'x', function()
  return without_yank('x')
end, 'Delete without yanking', { expr = true })
map('n', 'dd', function()
  local first = vim.fn.line('.')
  local lines = vim.fn.getline(first, first + vim.v.count1 - 1)
  return blank(lines) and without_yank('dd') or 'dd'
end, 'Delete line (keep the register if blank)', { expr = true })
map('x', 'd', function()
  local region = vim.fn.getregion(
    vim.fn.getpos('v'),
    vim.fn.getpos('.'),
    { type = vim.fn.mode() }
  )
  return blank(region) and without_yank('d') or 'd'
end, 'Delete selection (keep the register if blank)', { expr = true })
map('o', 'p', function()
  if vim.wo.diff and vim.v.operator == 'd' then
    local count = vim.v.count > 0 and vim.v.count or ''
    return ('<Esc><Cmd>diffput %s<CR>'):format(count)
  end
  return 'i('
end, 'Inside parentheses', { expr = true })
