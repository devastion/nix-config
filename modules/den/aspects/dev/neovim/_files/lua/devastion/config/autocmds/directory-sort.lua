local util = require('devastion.utils')

vim.api.nvim_create_autocmd('User', {
  group = util.group('directory-sort'),
  pattern = 'DirReadPost',
  desc = 'List folders first',
  callback = function()
    vim.cmd([[silent keeppatterns g/[^\/]$/m$]])
  end,
})
