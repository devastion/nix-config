local util = require('devastion.utils')

local group = util.group('relative-number')

vim.api.nvim_create_autocmd('InsertEnter', {
  group = group,
  desc = 'Absolute numbers while typing',
  callback = function()
    vim.w.had_relativenumber = vim.wo.relativenumber
    vim.wo[0][0].relativenumber = false
  end,
})
vim.api.nvim_create_autocmd('InsertLeave', {
  group = group,
  desc = 'Relative numbers after typing',
  callback = function()
    if vim.w.had_relativenumber then vim.wo[0][0].relativenumber = true end
    vim.w.had_relativenumber = nil
  end,
})
vim.api.nvim_create_autocmd('CmdlineEnter', {
  group = group,
  pattern = ':',
  desc = 'Absolute numbers while typing a command',
  callback = function()
    if not vim.wo.relativenumber then return end
    vim.w.had_relativenumber = true
    vim.wo[0][0].relativenumber = false
    vim.cmd.redraw()
  end,
})
vim.api.nvim_create_autocmd('CmdlineLeave', {
  group = group,
  pattern = ':',
  desc = 'Relative numbers after a command',
  callback = function()
    if vim.w.had_relativenumber then vim.wo[0][0].relativenumber = true end
    vim.w.had_relativenumber = nil
  end,
})
