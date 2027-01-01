local util = require('devastion.utils')

local helpers = { help = true, quickfix = true }

vim.api.nvim_create_autocmd('QuitPre', {
  group = util.group('close-helpers'),
  desc = 'Close help and lists with the last window',
  callback = function()
    if helpers[vim.bo.buftype] or vim.bo.modified then return end
    local others = {} ---@type integer[]
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if
        win ~= vim.api.nvim_get_current_win()
        and vim.api.nvim_win_get_config(win).relative == ''
      then
        if not helpers[vim.bo[vim.api.nvim_win_get_buf(win)].buftype] then
          return
        end
        others[#others + 1] = win
      end
    end
    for _, win in ipairs(others) do
      vim.api.nvim_win_close(win, false)
    end
  end,
})
