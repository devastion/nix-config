local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'which-key.nvim' }, function()
  require('which-key').setup({
    preset = 'helix',
    delay = 0,
    triggers = {
      { '<auto>', mode = 'nixsoc' },
      { 's', mode = { 'n', 'x' } },
    },
    spec = {
      mode = { 'n', 'x', 'o' },
      { '<leader><Tab>', group = 'tab' },
      { '<leader>a', group = 'agent' },
      { '<leader>as', group = 'session' },
      { '<leader>b', group = 'buffer' },
      { '<leader>c', group = 'code' },
      { '<leader>d', group = 'debug' },
      { '<leader>f', group = 'find' },
      { '<leader>F', group = 'file' },
      { '<leader>g', group = 'git' },
      { '<leader>gh', group = 'hunk' },
      { '<leader>h', group = 'anchor' },
      { '<leader>P', group = 'project' },
      { '<leader>q', group = 'quit/session' },
      { '<leader>r', group = 'refactor' },
      { '<leader>s', group = 'search' },
      { '<leader>t', group = 'test' },
      { '<leader>u', group = 'toggle' },
      { '<leader>x', group = 'diagnostics/quickfix' },
      { '<leader>y', group = 'copy' },
      { '[', group = 'previous' },
      { ']', group = 'next' },
      { 'gr', group = 'lsp' },
      { 'gs', group = 'substitute' },
      { 's', group = 'surround/operators' },
    },
    win = { no_overlap = false },
    icons = {
      breadcrumb = '󰄾',
      separator = '',
      group = '',
      ellipsis = '',
      keys = { Space = ' ' },
    },
    sort = { 'group', 'alphanum' },
  })
end)

lazy.later(load)
util.map('n', '<leader>?', function()
  load()
  require('which-key').show({ keys = '<leader>' })
end, 'Key help')
