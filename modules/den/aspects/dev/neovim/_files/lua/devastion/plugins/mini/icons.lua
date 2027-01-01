local lazy = require('devastion.utils.lazy')

local load = lazy.load({ 'mini.nvim' }, function()
  local icons = require('mini.icons')
  icons.setup()
  icons.mock_nvim_web_devicons()
end)

lazy.later(load)

return load
