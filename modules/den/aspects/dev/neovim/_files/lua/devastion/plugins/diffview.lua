local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'diffview-plus.nvim' })
lazy.on('diffview', 'CmdUndefined', load, 'Diffview*')

util.map('n', '<leader>gv', '<Cmd>DiffviewOpen<CR>', 'Review changes')
util.map('n', '<leader>gd', '<Cmd>DiffviewOpen -- %<CR>', 'Diff file')
util.map('n', '<leader>gf', '<Cmd>DiffviewFileHistory %<CR>', 'File history')
