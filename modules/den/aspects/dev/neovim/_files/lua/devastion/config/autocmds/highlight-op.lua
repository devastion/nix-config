local util = require('devastion.utils')

vim.api.nvim_create_autocmd({ 'TextYankPost', 'TextPutPost' }, {
  group = util.group('highlight-op'),
  desc = 'Highlight yanked and put text',
  callback = function()
    vim.hl.hl_op()
  end,
})
