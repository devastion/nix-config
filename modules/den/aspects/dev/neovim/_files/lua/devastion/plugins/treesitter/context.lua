local lazy = require('devastion.utils.lazy')
local toggle = require('devastion.utils.toggle')
local util = require('devastion.utils')

local load = lazy.load({ 'nvim-treesitter-context' }, function()
  require('treesitter-context').setup({ max_lines = 3 })
end)
lazy.on_file('nvim-treesitter-context', load)

util.map('n', '[u', function()
  load()
  require('treesitter-context').go_to_context(vim.v.count1)
end, 'Go to context')

toggle.map('x', 'sticky context', function()
  load()
  require('treesitter-context').toggle()
  return require('treesitter-context').enabled()
end)
