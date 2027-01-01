local util = require('devastion.utils')

vim.api.nvim_create_autocmd('FileType', {
  group = util.group('format-options'),
  desc = 'Start a plain line with o and O',
  callback = function()
    vim.opt_local.formatoptions:remove('o')
  end,
})
