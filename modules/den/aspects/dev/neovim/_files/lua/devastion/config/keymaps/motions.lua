local util = require('devastion.utils')

local map = util.map

for key, desc in pairs({
  j = 'Down (display line, counted jumps)',
  k = 'Up (display line, counted jumps)',
}) do
  map({ 'n', 'x' }, key, function()
    local count = vim.v.count
    if count == 0 then return 'g' .. key end
    if vim.fn.mode() == 'n' then return ("m'%d%s"):format(count, key) end
    return key
  end, desc, { expr = true })
end
map('x', 'g/', [[<Esc>/\%V]], 'Search in visual selection', { silent = false })
map('n', '[j', '<C-o>', 'Older jump')
map('n', ']j', '<C-i>', 'Newer jump')

---@param flags string
local function conflict(flags)
  if vim.fn.search([[^<\{7}]], 'nw') == 0 then
    util.warn('No merge conflicts')
    return
  end
  local marker = [[^\%(<\{7}\|=\{7}\|>\{7}\||\{7}\)\%(\s\|$\)]]
  vim.cmd.normal({ "m'", bang = true })
  for _ = 1, vim.v.count1 do
    vim.fn.search(marker, flags)
  end
end
map('n', '[x', function()
  conflict('bW')
end, 'Previous merge conflict marker')
map('n', ']x', function()
  conflict('W')
end, 'Next merge conflict marker')
