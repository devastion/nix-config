local project = require('devastion.utils.project')
local util = require('devastion.utils')

vim.api.nvim_create_autocmd('BufEnter', {
  group = util.group('project-cwd'),
  desc = 'Use the project root as working directory of the window',
  callback = function(ev)
    local name = vim.api.nvim_buf_get_name(ev.buf)
    if
      vim.bo[ev.buf].buftype ~= ''
      or name == ''
      or name:find('^%a[%w+.-]*://')
    then
      return
    end
    local root = project.root(ev.buf)
    if root and root ~= vim.fn.getcwd() then
      vim.cmd.lcd({ args = { root }, magic = { file = false } })
    end
  end,
})
