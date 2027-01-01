local lazy = require('devastion.utils.lazy')

local load = lazy.load({ 'quicker.nvim' }, function()
  require('quicker').setup()
end)

lazy.on('quicker', 'FileType', load, 'qf')
