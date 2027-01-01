local map = require('devastion.utils').map

map('n', '<leader>cd', vim.diagnostic.open_float, 'Show diagnostics')
map('n', '<leader>cc', function()
  vim.diagnostic.reset(nil, 0)
end, 'Clear diagnostics')
map('n', '<leader>xQ', vim.diagnostic.setqflist, 'Diagnostics to quickfix')

for lhs, item in pairs({
  ['[e'] = { -1, 'Previous error' },
  [']e'] = { 1, 'Next error' },
}) do
  map('n', lhs, function()
    vim.diagnostic.jump({
      count = item[1] * vim.v.count1,
      severity = vim.diagnostic.severity.ERROR,
    })
  end, item[2])
end
