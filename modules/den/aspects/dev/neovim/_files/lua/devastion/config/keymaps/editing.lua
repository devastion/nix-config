local map = require('devastion.utils').map

local cursors = vim.api.nvim_create_namespace('nvim.multicursor')
map('n', '<Esc>', function()
  vim.cmd.nohlsearch()
  vim.api.nvim_buf_clear_namespace(0, cursors, 0, -1)
  vim.api.nvim_exec_autocmds(
    'User',
    { pattern = 'DevastionEscape', modeline = false }
  )
end, 'Clear search highlight, cursors and notifications')

map('x', '<', '<gv', 'Indent left, keep selection')
map('x', '>', '>gv', 'Indent right, keep selection')
map('i', '<A-j>', '<Esc><Cmd>silent! m .+1<CR>==gi', 'Move line down')
map('i', '<A-k>', '<Esc><Cmd>silent! m .-2<CR>==gi', 'Move line up')
map('n', 'gco', 'o<Esc>V"_cx<Esc><Cmd>normal gcc<CR>fxa<BS>', 'Comment below')
map('n', 'gcO', 'O<Esc>V"_cx<Esc><Cmd>normal gcc<CR>fxa<BS>', 'Comment above')

for char in (',.;:!?=-_/'):gmatch('.') do
  map('i', char, '<C-g>u' .. char, 'Undo breakpoint on ' .. char)
end
