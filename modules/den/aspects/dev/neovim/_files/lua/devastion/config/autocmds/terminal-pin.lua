local util = require('devastion.utils')

vim.api.nvim_create_autocmd({ 'TermOpen', 'BufWinEnter' }, {
  group = util.group('terminal-pin'),
  desc = 'Keep terminal windows open when closing the other windows',
  callback = function(ev)
    local win = vim.api.nvim_get_current_win()
    if vim.api.nvim_win_get_buf(win) ~= ev.buf then return end
    if vim.bo[ev.buf].buftype == 'terminal' then
      vim.wo[win].winpinned = true
      vim.w[win].terminal_pin = true
    elseif vim.w[win].terminal_pin then
      vim.wo[win].winpinned = false
      vim.w[win].terminal_pin = nil
    end
  end,
})
