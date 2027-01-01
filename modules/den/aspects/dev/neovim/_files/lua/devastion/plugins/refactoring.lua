local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'refactoring.nvim' })

for key, action in pairs({
  e = { 'extract_func', 'Extract function' },
  E = { 'extract_func_to_file', 'Extract function to file' },
  v = { 'extract_var', 'Extract variable' },
  i = { 'inline_var', 'Inline variable' },
  I = { 'inline_func', 'Inline function' },
}) do
  util.map({ 'n', 'x' }, '<leader>r' .. key, function()
    load()
    return require('refactoring')[action[1]]()
  end, action[2], { expr = true })
end
util.map({ 'n', 'x' }, '<leader>rs', function()
  load()
  require('refactoring').select_refactor()
end, 'Select refactor')
