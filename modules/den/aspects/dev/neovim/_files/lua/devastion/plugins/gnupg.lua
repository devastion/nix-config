local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

vim.g.GPGExecutable = 'gpg --trust-model always --keyid-format 0xlong'
vim.g.GPGUsePipes = 1

vim.api.nvim_create_autocmd('BufReadCmd', {
  group = util.group('gnupg'),
  pattern = { '*.gpg', '*.pgp', '*.asc' },
  once = true,
  desc = 'Encrypt to my own key by default',
  callback = function()
    local keys = vim
      .system({ 'gpg', '--list-secret-keys', '--with-colons' }, { text = true })
      :wait().stdout or ''
    local key = keys:match('\nfpr:+(%x+):') or keys:match('^fpr:+(%x+):')
    vim.g.GPGDefaultRecipients = { key }
  end,
})

lazy.load({ 'vim-gnupg' })()
