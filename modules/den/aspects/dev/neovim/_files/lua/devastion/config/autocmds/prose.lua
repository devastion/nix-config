local util = require('devastion.utils')

vim.api.nvim_create_autocmd('FileType', {
  group = util.group('prose'),
  pattern = { 'gitcommit', 'mail', 'markdown', 'mdx', 'text' },
  desc = 'Wrap and check spelling in prose',
  callback = function(ev)
    vim.wo[0][0].wrap = true
    vim.wo[0][0].breakindentopt = 'list:-1'
    vim.wo[0][0].spell = vim.bo[ev.buf].buftype ~= 'nofile'
    vim.b[ev.buf].miniindentscope_disable = true
  end,
})
