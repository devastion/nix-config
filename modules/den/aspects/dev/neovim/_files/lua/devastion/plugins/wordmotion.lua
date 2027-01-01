local lazy = require('devastion.utils.lazy')

vim.g.wordmotion_mappings = { aw = 'av', iw = 'iv' }
lazy.later(lazy.load({ 'vim-wordmotion' }))
