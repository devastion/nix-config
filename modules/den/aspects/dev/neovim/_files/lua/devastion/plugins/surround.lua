local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

vim.g.nvim_surround_no_mappings = true

lazy.later(
  lazy.load(
    { 'which-key.nvim', 'nvim-surround', 'nvim-surround-wk' },
    function()
      require('nvim-surround-wk').setup()
    end
  )
)

util.map('n', 'sa', '<Plug>(nvim-surround-normal)', 'Add surround')
util.map('x', 'sa', '<Plug>(nvim-surround-visual)', 'Add surround')
util.map('n', 'sd', '<Plug>(nvim-surround-delete)', 'Delete surround')
util.map('n', 'sr', '<Plug>(nvim-surround-change)', 'Replace surround')
