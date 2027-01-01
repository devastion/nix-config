local map = require('devastion.utils').map

vim.b.miniindentscope_disable = true
if vim.bo.buftype == 'help' then
  vim.wo[0][0].signcolumn = 'no'
  vim.wo[0][0].wrap = true
  map('n', '<CR>', '<C-]>', 'Jump to tag', { buf = 0 })
  map('n', '<BS>', '<C-t>', 'Jump back', { buf = 0 })
end
