local common = require('file-operations.common')
local lsp = require('file-operations.lsp')

local trash = {}

function trash.trash()
  local path = common.current_file()
  if not path then return end
  if vim.fn.executable('trash-put') == 0 then
    return common.fail('trash-put is not installed; nothing trashed')
  end
  local buf = vim.api.nvim_get_current_buf()
  local name = common.tilde(path)
  if vim.bo.modified then
    local question = name .. ' has unsaved changes. Save them, then trash it?'
    if vim.fn.confirm(question, '&Save and trash\n&Cancel', 2) ~= 1 then
      return
    end
    local ok, err = pcall(vim.cmd.write)
    if not ok or vim.bo.modified then
      return common.fail('Not saved, so not trashed: ' .. (err or name))
    end
  elseif
    vim.fn.confirm(('Move %s to the trash?'):format(name), '&Yes\n&No', 2) ~= 1
  then
    return
  end
  local items = { { path = path } }
  local apply = lsp.will('Delete', items)
  local process = common.run({ 'trash-put', '--', path })
  if not process then
    return common.fail('Trash failed: cannot run trash-put')
  end
  local result = process:wait()
  if result.code ~= 0 then
    return common.fail('Trash failed: ' .. vim.trim(result.stderr or ''))
  end
  local changed = apply()
  lsp.did('Delete', items)
  vim.api.nvim_buf_delete(buf, { force = true })
  vim.notify('Trashed ' .. name)
  lsp.offer_save(changed)
end

return trash
