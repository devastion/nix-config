local map = require('devastion.utils').map

for key, tab in pairs({
  n = { 'tabnew', 'New tab' },
  d = { 'tabclose', 'Close tab' },
  o = { 'tabonly', 'Close other tabs' },
  ['0'] = { 'tabfirst', 'First tab' },
  ['$'] = { 'tablast', 'Last tab' },
  ['['] = { 'tabprevious', 'Previous tab' },
  [']'] = { 'tabnext', 'Next tab' },
  e = { 'tabedit .', 'Open directory in new tab' },
}) do
  map('n', '<leader><Tab>' .. key, ('<Cmd>%s<CR>'):format(tab[1]), tab[2])
end
