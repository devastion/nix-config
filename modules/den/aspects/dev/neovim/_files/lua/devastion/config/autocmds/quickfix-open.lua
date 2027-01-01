local util = require('devastion.utils')

vim.api.nvim_create_autocmd('QuickFixCmdPost', {
  group = util.group('quickfix-open'),
  desc = 'Open the list after :grep and :make',
  callback = function(ev)
    vim.cmd(vim.startswith(ev.match, 'l') and 'lwindow' or 'cwindow')
  end,
})
