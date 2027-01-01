local root = vim.fs.dirname(vim.fs.abspath(arg[0]))
local home = vim.fn.tempname()
vim.fn.mkdir(home, 'p')
vim.env.HOME = home
for _, name in ipairs({ 'agent.nvim', 'file-operations.nvim' }) do
  vim.opt.runtimepath:prepend(vim.fs.joinpath(root, '../start', name))
end
package.path = root .. '/?.lua;' .. package.path
vim.o.swapfile = false
vim.o.shadafile = 'NONE'
vim.cmd('runtime! plugin/agent.lua plugin/file-operations.lua')

arg = { [0] = 'busted', root, '--pattern=_spec' }
require('busted.runner')({ standalone = false })
