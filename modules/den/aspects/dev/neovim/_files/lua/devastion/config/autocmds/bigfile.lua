local limit = 1024 * 1024
local group = require('devastion.utils').group('bigfile')

vim.api.nvim_create_autocmd('BufReadPost', {
  group = group,
  desc = 'Open large files without their own filetype',
  callback = function(ev)
    local stat = vim.uv.fs_stat(vim.api.nvim_buf_get_name(ev.buf))
    if stat and stat.size > limit then vim.bo[ev.buf].filetype = 'bigfile' end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = 'bigfile',
  desc = 'Open large files without swap and undo files',
  callback = function(ev)
    vim.bo[ev.buf].swapfile = false
    vim.bo[ev.buf].undofile = false
    vim.b[ev.buf].miniindentscope_disable = true
  end,
})
