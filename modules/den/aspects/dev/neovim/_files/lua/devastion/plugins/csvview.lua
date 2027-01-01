local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'csvview.nvim' })
vim.api.nvim_create_autocmd('FileType', {
  group = util.group('csvview'),
  pattern = { 'csv', 'tsv' },
  desc = 'Align the columns',
  callback = function(ev)
    load()
    require('csvview').enable(ev.buf)
  end,
})
