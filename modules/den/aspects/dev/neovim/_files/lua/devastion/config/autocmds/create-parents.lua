local util = require('devastion.utils')

vim.api.nvim_create_autocmd('BufWritePre', {
  group = util.group('create-parents'),
  desc = 'Create missing parent folders',
  callback = function(ev)
    if ev.match:find('^%w%w+://') then return end
    vim.fn.mkdir(vim.fs.dirname(vim.fs.abspath(ev.match)), 'p')
  end,
})
