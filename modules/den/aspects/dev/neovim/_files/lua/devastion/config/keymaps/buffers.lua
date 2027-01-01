local util = require('devastion.utils')

local map = util.map

map('n', '<leader>`', function()
  if vim.fn.bufnr('#') == -1 then
    util.warn('No alternate buffer')
    return
  end
  vim.cmd.buffer('#')
end, 'Alternate buffer')
map('n', '<leader>bn', '<Cmd>enew<CR>', 'New buffer')
map('n', '<leader>bo', function()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if
      buf ~= vim.api.nvim_get_current_buf()
      and vim.bo[buf].buflisted
      and not vim.bo[buf].modified
      and vim.bo[buf].buftype ~= 'terminal'
    then
      vim.api.nvim_buf_delete(buf, {})
    end
  end
end, 'Delete other buffers (keep modified)')
