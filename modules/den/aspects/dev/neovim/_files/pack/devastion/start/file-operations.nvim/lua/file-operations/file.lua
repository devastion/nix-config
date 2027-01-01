local common = require('file-operations.common')
local config = require('file-operations.config')

local file = {}

function file.make_executable()
  local path = common.current_file()
  if not path then return end
  local stat, err = vim.uv.fs_stat(path)
  if stat then
    local mode = bit.bor(stat.mode, tonumber('111', 8))
    err = select(2, vim.uv.fs_chmod(path, mode))
  end
  if err then return common.fail('chmod failed: ' .. err) end
  vim.notify('Made executable: ' .. vim.fs.basename(path))
end

function file.reveal()
  local path = common.current_file()
  if not path then return end
  local command = vim.fn.has('mac') == 1 and { 'open', '-R', path }
    or {
      'dbus-send',
      '--session',
      '--print-reply',
      '--dest=org.freedesktop.FileManager1',
      '/org/freedesktop/FileManager1',
      'org.freedesktop.FileManager1.ShowItems',
      'array:string:' .. vim.uri.from_fname(path):gsub(',', '%%2C'),
      'string:',
    }
  local function open_folder()
    local _, err = vim.ui.open(vim.fs.dirname(path))
    if err then common.fail('Cannot show the file: ' .. err) end
  end
  local process = common.run(command, function(result)
    if result.code ~= 0 then vim.schedule(open_folder) end
  end)
  if not process then open_folder() end
end

function file.diff_saved()
  local path = common.current_file()
  if not path then return end
  local stat = vim.uv.fs_stat(path)
  if vim.bo.buftype ~= '' or not stat or stat.type ~= 'file' then
    return common.warn('The current buffer has no saved file to compare')
  end
  local source = vim.api.nvim_get_current_buf()
  local saved = vim.api.nvim_create_buf(false, true)
  vim.bo[saved].bufhidden = 'wipe'
  if config.options.is_secret(source) then
    config.options.on_secret_copy(saved)
  end
  local ok, err = pcall(vim.api.nvim_buf_call, saved, function()
    vim.cmd('silent read ++edit ' .. vim.fn.fnameescape(path))
    vim.cmd('silent 1delete _')
  end)
  if not ok then
    vim.api.nvim_buf_delete(saved, { force = true })
    return common.fail('Cannot read the saved file: ' .. err)
  end
  vim.bo[saved].filetype = vim.bo[source].filetype
  vim.bo[saved].modifiable = false
  vim.cmd.diffthis()
  vim.api.nvim_open_win(saved, true, { split = 'right' })
  vim.cmd.diffthis()
  vim.keymap.set('n', 'q', '<Cmd>close<CR>', {
    desc = 'Close comparison',
    silent = true,
    buf = saved,
  })
end

return file
