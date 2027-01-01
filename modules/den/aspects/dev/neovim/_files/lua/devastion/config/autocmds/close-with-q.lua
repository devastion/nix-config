local util = require('devastion.utils')

vim.api.nvim_create_autocmd('FileType', {
  group = util.group('close-with-q'),
  pattern = { 'help', 'qf', 'query', 'grug-far' },
  desc = 'Close helper windows with q',
  callback = function(ev)
    if vim.bo[ev.buf].buftype == '' then return end
    vim.bo[ev.buf].buflisted = false
    util.map('n', 'q', '<Cmd>close<CR>', 'Close window', { buf = ev.buf })
  end,
})
