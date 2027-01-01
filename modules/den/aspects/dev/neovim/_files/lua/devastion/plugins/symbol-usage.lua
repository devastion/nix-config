local lazy = require('devastion.utils.lazy')

lazy.later(lazy.load({ 'symbol-usage.nvim' }, function()
  require('symbol-usage').setup()
end))
