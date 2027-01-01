local map = require('devastion.utils').map

vim.api.nvim_win_set_cursor(0, { 1, 0 })
for key, action in pairs({
  d = 'Drop',
  e = 'Edit',
  f = 'Fixup',
  p = 'Pick',
  r = 'Reword',
  s = 'Squash',
}) do
  map('n', key, function()
    local view = vim.fn.winsaveview()
    local first = vim.fn.line('.')
    local last = math.min(first + vim.v.count1 - 1, vim.fn.line('$'))
    vim.cmd(('%d,%d%s'):format(first, last, action))
    vim.fn.winrestview(view)
  end, action .. ' commit', { buf = 0, nowait = true })
  map(
    'x',
    key,
    (':%s<CR>'):format(action),
    action .. ' commits',
    { buf = 0, nowait = true }
  )
end
