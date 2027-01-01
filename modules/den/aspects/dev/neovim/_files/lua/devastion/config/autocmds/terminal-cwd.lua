local hosts = { '', 'localhost', vim.uv.os_gethostname():lower() }

vim.api.nvim_create_autocmd('TermRequest', {
  group = require('devastion.utils').group('follow'),
  desc = 'Follow the folder of the shell in a terminal',
  callback = function(ev)
    local host, folder =
      ev.data.sequence:match('^\27%]7;kitty%-shell%-cwd://([^/]*)(/.*)$')
    if not folder or not vim.list_contains(hosts, host:lower()) then return end
    if vim.fn.isdirectory(folder) == 0 then return end
    vim.api.nvim_buf_call(ev.buf, function()
      vim.cmd.bcd({ args = { folder }, magic = { file = false } })
    end)
  end,
})
