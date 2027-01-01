local util = require('devastion.utils')

vim.api.nvim_create_autocmd('BufWritePre', {
  group = util.group('trim-spaces'),
  desc = 'Trim trailing spaces',
  callback = function(ev)
    local buffer = vim.b[ev.buf]
    if
      vim.bo[ev.buf].buftype ~= ''
      or vim.bo[ev.buf].binary
      or buffer.secret
      or buffer.skip_format
      or (buffer.editorconfig or {}).trim_trailing_whitespace ~= nil
      or vim.list_contains(
        { 'bigfile', 'diff', 'gitsendemail', 'mail', 'markdown', 'mdx' },
        vim.bo[ev.buf].filetype
      )
    then
      return
    end
    local view = vim.fn.winsaveview()
    vim.cmd([[keepjumps keeppatterns %s/\s\+$//e]])
    vim.fn.winrestview(view)
  end,
})
