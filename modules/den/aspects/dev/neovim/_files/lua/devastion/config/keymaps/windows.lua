local map = require('devastion.utils').map

map('t', '<C-q>', [[<C-\><C-n>]], 'Leave terminal mode')
map('n', '[w', '<C-w>p', 'Previously focused window')
map('n', ']w', '<C-w>w', 'Next window')
