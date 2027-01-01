if not vim.g.neovide then return end

local map = require('devastion.utils').map

map('x', '<D-c>', '"+y', 'Copy')
map({ 'n', 'x', 'i', 'c', 't' }, '<D-v>', function()
  vim.api.nvim_paste(vim.fn.getreg('+'), true, -1)
end, 'Paste')
map({ 'n', 'x', 'i' }, '<D-s>', '<Cmd>write<CR>', 'Save')
