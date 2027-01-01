local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

lazy.later(lazy.load({ 'mini.nvim' }, function()
  require('mini.align').setup({
    mappings = { start = 'gl', start_with_preview = 'gL' },
  })
  require('mini.move').setup()
  local operators = require('mini.operators')
  local off = { prefix = '' }
  operators.setup({
    evaluate = off,
    exchange = off,
    multiply = off,
    replace = off,
    sort = off,
  })
  operators.make_mappings(
    'replace',
    { textobject = 'ss', line = 'sS', selection = 'ss' }
  )
  operators.make_mappings(
    'exchange',
    { textobject = 'sx', line = 'sX', selection = 'sx' }
  )
  operators.make_mappings(
    'evaluate',
    { textobject = 's=', line = 's+', selection = 's=' }
  )
  operators.make_mappings(
    'multiply',
    { textobject = 'sm', line = 'sM', selection = 'sm' }
  )
  operators.make_mappings(
    'sort',
    { textobject = 'so', line = 'sO', selection = 'so' }
  )
  require('mini.pairs').setup({
    mappings = {
      ['"'] = { neigh_pattern = '^[^\\"]' },
      ["'"] = { neigh_pattern = "^[^%w\\']" },
      ['`'] = { neigh_pattern = '^[^\\`]' },
    },
  })
end))

local function toggle()
  vim.g.minipairs_disable = not vim.g.minipairs_disable
  vim.notify('pairs ' .. (vim.g.minipairs_disable and 'off' or 'on'))
end

util.map('n', '<leader>up', toggle, 'Toggle bracket pairs')
vim.api.nvim_create_user_command(
  'PairsToggle',
  toggle,
  { desc = 'Toggle bracket pairs' }
)
vim.api.nvim_create_autocmd('FileType', {
  group = util.group('plain-quote'),
  pattern = { 'nix', 'rust' },
  desc = 'Type a single quote without its pair',
  callback = function(ev)
    util.map('i', "'", "'", 'Plain quote', { buf = ev.buf })
  end,
})
