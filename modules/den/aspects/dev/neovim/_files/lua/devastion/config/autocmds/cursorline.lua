local util = require('devastion.utils')

local group = util.group('cursorline')

vim.api.nvim_create_autocmd('WinLeave', {
  group = group,
  desc = 'Hide the cursor line in other windows',
  callback = function()
    if vim.wo.cursorline and vim.api.nvim_win_get_config(0).relative == '' then
      vim.w.had_cursorline = true
      vim.wo[0][0].cursorline = false
    end
  end,
})
vim.api.nvim_create_autocmd('WinEnter', {
  group = group,
  desc = 'Show the cursor line in this window',
  callback = function()
    if vim.w.had_cursorline then
      vim.w.had_cursorline = nil
      vim.wo[0][0].cursorline = true
    end
  end,
})
