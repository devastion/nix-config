local lazy = require('devastion.utils.lazy')
local map = require('devastion.utils').map

local load = lazy.load({ 'mini.nvim' })

map('n', '<leader>bd', function()
  load()
  require('mini.bufremove').delete()
end, 'Delete buffer')
map('n', '<leader>bD', function()
  load()
  require('mini.bufremove').delete(0, true)
end, 'Delete buffer (discard changes)')
