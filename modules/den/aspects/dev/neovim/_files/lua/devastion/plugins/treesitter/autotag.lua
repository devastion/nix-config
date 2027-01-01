local lazy = require('devastion.utils.lazy')

lazy.on(
  'nvim-ts-autotag',
  { 'BufReadPre', 'BufNewFile' },
  lazy.load({ 'nvim-ts-autotag' }, function()
    require('nvim-ts-autotag').setup({ aliases = { mdx = 'html' } })
  end)
)
