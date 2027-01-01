local lazy = require('devastion.utils.lazy')

local load = lazy.load({ 'lazydev.nvim' }, function()
  require('lazydev').setup()
end)
lazy.on('lazydev', 'FileType', load, 'lua')
