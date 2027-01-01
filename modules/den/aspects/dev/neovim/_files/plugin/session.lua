local session = require('devastion.utils.session')
local util = require('devastion.utils')

vim.api.nvim_create_autocmd('VimEnter', {
  group = util.group('session.restore'),
  nested = true,
  desc = 'Restore the session of this folder',
  callback = session.start,
})
vim.api.nvim_create_autocmd('VimLeavePre', {
  group = util.group('session.save'),
  desc = 'Save the session of this folder',
  callback = session.finish,
})

util.map('n', '<leader>qR', function()
  local file = session.path(true)
  if not vim.uv.fs_stat(file) then file = session.path(false) end
  if not vim.uv.fs_stat(file) then
    util.warn('No session for this folder')
  elseif session.ready() then
    session.load(file)
  end
end, 'Restore session')
util.map('n', '<leader>qr', function()
  local files = vim.fn.globpath(session.folder, '*.vim', true, true)
  table.sort(files, function(a, b)
    return vim.fn.getftime(a) > vim.fn.getftime(b)
  end)
  vim.ui.select(files, {
    prompt = 'Session',
    format_item = function(file)
      local name = vim.fs.basename(file):gsub('%-%x+%.vim$', '')
      return (name:gsub('%%%%', ' @ '):gsub('%%', '/'))
    end,
  }, function(file)
    if not file or not session.ready() then return end
    session.save()
    session.load(file)
  end)
end, 'Select session')
util.map('n', '<leader>qd', function()
  session.discard()
  vim.notify('This session will not be saved')
end, 'Stop saving the session')
