local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'mini.nvim' }, function()
  local notify = require('mini.notify')
  local dismissed = 0
  notify.setup({
    content = {
      sort = function(items)
        return notify.default_sort(vim.tbl_filter(function(item)
          return item.ts_add > dismissed
        end, items))
      end,
    },
    window = { winblend = 0 },
  })
  vim.api.nvim_create_autocmd('User', {
    group = util.group('notify'),
    pattern = 'DevastionEscape',
    desc = 'Dismiss notifications',
    callback = function()
      local seconds, microseconds = vim.uv.gettimeofday()
      dismissed = seconds + microseconds / 1e6
      notify.refresh()
    end,
  })
end)

lazy.later(load)
vim.api.nvim_create_user_command('Notifications', function()
  load()
  require('mini.notify').show_history()
end, { desc = 'Show earlier notifications' })
