local map = require('devastion.utils').map

map('n', '<leader>qq', '<Cmd>confirm qall<CR>', 'Quit all (confirm changes)')
map('n', '<leader>qQ', '<Cmd>wqall<CR>', 'Write and quit all')
map('n', '<leader>w', '<Cmd>write<CR>', 'Write buffer')
map({ 'n', 'i' }, '<C-s>', '<Cmd>update<CR>', 'Save file')
map({ 'x', 's' }, '<C-s>', '<Cmd>update<CR><Esc>', 'Save file')
