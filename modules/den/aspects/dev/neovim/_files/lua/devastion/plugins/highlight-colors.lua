local lazy = require('devastion.utils.lazy')

lazy.later(lazy.load({ 'nvim-highlight-colors' }, function()
  require('nvim-highlight-colors').setup({ exclude_filetypes = { 'bigfile' } })
end))
