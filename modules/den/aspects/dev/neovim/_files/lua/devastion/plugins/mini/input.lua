local lazy = require('devastion.utils.lazy')

local load = lazy.load({ 'mini.nvim' }, function()
  require('mini.input').setup()
end)

lazy.ui('input', load)
