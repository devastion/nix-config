local util = require('devastion.utils')

vim.api.nvim_create_autocmd('BufReadPost', {
  group = util.group('restore-cursor'),
  desc = 'Restore the last cursor position',
  callback = function(ev)
    local filetype = vim.filetype.match({ buf = ev.buf }) or ''
    if
      vim.bo[ev.buf].buftype ~= ''
      or vim.wo.diff
      or filetype == 'gitrebase'
      or filetype:find('commit')
      or vim.api.nvim_get_current_buf() ~= ev.buf
    then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      vim.api.nvim_win_set_cursor(0, mark)
    end
  end,
})
