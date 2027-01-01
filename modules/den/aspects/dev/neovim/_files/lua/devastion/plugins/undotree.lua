local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'nvim.undotree' })

util.map('n', '<leader>uu', function()
  load()
  vim.cmd.Undotree()
end, 'Toggle undo tree panel')
