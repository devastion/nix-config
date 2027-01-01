local map = require('devastion.utils').map

map('n', '<leader>ca', vim.lsp.buf.code_action, 'Code action')
map('n', '<leader>cm', vim.lsp.buf.rename, 'Rename symbol')

map('n', '<leader>ci', '<Cmd>checkhealth vim.lsp<CR>', 'LSP health')
