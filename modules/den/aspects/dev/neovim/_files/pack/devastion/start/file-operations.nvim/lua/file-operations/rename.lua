local common = require('file-operations.common')
local config = require('file-operations.config')
local lsp = require('file-operations.lsp')

local rename = {}

---@param path string
---@param any_case boolean
---@return integer[]
local function buffers_at(path, any_case)
  local function key(name)
    local folder, base = vim.fs.dirname(name), vim.fs.basename(name)
    return (vim.uv.fs_realpath(folder) or folder)
      .. '/'
      .. (any_case and base:lower() or base)
  end
  local wanted = key(path)
  return vim.tbl_filter(function(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    return name ~= '' and not name:match('^%w+://') and key(name) == wanted
  end, vim.api.nvim_list_bufs())
end

---@param buf integer
---@return boolean
local function is_modified(buf)
  return vim.bo[buf].modified
end

---@param buf integer
---@return boolean
local function in_sync(buf)
  if not vim.api.nvim_buf_is_loaded(buf) then return true end
  local changed = false
  local watch = vim.api.nvim_create_autocmd('FileChangedShell', {
    buf = buf,
    desc = 'Notice a file that changed on disk and was not read again',
    callback = function()
      changed = true
    end,
  })
  vim.cmd.checktime(buf)
  vim.api.nvim_del_autocmd(watch)
  return not changed
end

---@param buf integer
local function confirm_name(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype ~= '' or not vim.uv.fs_access(path, 'W') then
    return
  end
  local fixeol = vim.bo[buf].fixeol
  vim.bo[buf].fixeol = false
  local ok, err = pcall(vim.api.nvim_buf_call, buf, function()
    vim.cmd.write({
      bang = true,
      mods = { silent = true, keepalt = true, noautocmd = true },
    })
  end)
  vim.bo[buf].fixeol = fixeol
  if not ok then common.warn('Renamed, but not written again: ' .. err) end
end

---@param buf integer
---@param path string
local function set_name(buf, path)
  local clients = vim.lsp.get_clients({ bufnr = buf })
  for _, client in ipairs(clients) do
    vim.lsp.buf_detach_client(buf, client.id)
  end
  vim.api.nvim_buf_set_name(buf, path)
  if vim.api.nvim_buf_is_loaded(buf) then confirm_name(buf) end
  if config.options.is_secret(buf) then return end
  for _, client in ipairs(clients) do
    vim.lsp.buf_attach_client(buf, client.id)
  end
end

---@param from string
---@param to string
---@param case_only boolean
---@return string? error
local function rename_entry(from, to, case_only)
  local bufs = buffers_at(from, case_only)
  local replaced = case_only and {} or buffers_at(to, false)
  if not vim.iter(bufs):all(in_sync) then
    return 'the file changed on disk; reload it before renaming'
  end
  if vim.iter(bufs):any(is_modified) then
    return 'save the changes before renaming'
  end
  local ok, err = vim.uv.fs_rename(from, to)
  if not ok then return err end
  for _, buf in ipairs(replaced) do
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  for _, buf in ipairs(bufs) do
    set_name(buf, to)
  end
  for _, buf in ipairs(buffers_at(from, case_only)) do
    if
      not vim.list_contains(bufs, buf)
      and not vim.api.nvim_buf_is_loaded(buf)
    then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end
end

---@param from string
---@param to string
---@return string? problem
local function problem_with(from, to)
  local stat = vim.uv.fs_lstat(from)
  if not stat then return common.tilde(from) .. ' does not exist' end
  if stat.type == 'link' and vim.fs.dirname(from) ~= vim.fs.dirname(to) then
    local target = vim.uv.fs_readlink(from)
    if target and not vim.startswith(target, '/') then
      return 'moving a relative symlink to another folder would break it'
    end
  end
  if vim.iter(buffers_at(to, false)):any(is_modified) then
    return common.tilde(to) .. ' is open and has unsaved changes'
  end
  if common.encrypted(to) and not common.encrypted(from) then
    return 'renaming does not encrypt; write the buffer to the new name instead'
  end
  if common.encrypted(from) and not common.encrypted(to) then
    for _, buf in ipairs(buffers_at(from, false)) do
      if vim.bo[buf].buftype == 'acwrite' then
        return 'an encrypted file must keep a .gpg, .pgp or .asc name'
      end
    end
  end
end

---@param from string
---@param to string
---@return boolean moved
function rename.rename(from, to)
  from, to = common.absolute(from), common.absolute(to)
  if from == to then return false end
  local problem = problem_with(from, to)
  if problem then
    common.fail('Rename failed: ' .. problem)
    return false
  end
  local real = vim.uv.fs_realpath(from)
  local case_only = from:lower() == to:lower()
    and real ~= nil
    and vim.uv.fs_realpath(to) == real
  if vim.uv.fs_lstat(to) and not case_only then
    local question = common.tilde(to) .. ' already exists. Overwrite?'
    if vim.fn.confirm(question, '&Yes\n&No', 2) ~= 1 then return false end
  end
  if not common.mkdir(vim.fs.dirname(to)) then return false end

  local items = { { path = from, to = to } }
  local apply = lsp.will('Rename', items)
  local err ---@type string?
  if case_only or real ~= from then
    err = rename_entry(from, to, case_only)
  else
    local ok, message =
      pcall(vim.lsp.util.rename, from, to, { overwrite = true })
    if not ok then err = message:gsub('^.-:%d+: ', '') end
  end
  if not err and not case_only and vim.uv.fs_lstat(from) then
    err = 'the file did not move'
  end
  if err then
    common.fail('Rename failed: ' .. err)
    return false
  end
  local changed = apply()
  lsp.did('Rename', items)
  vim.notify('Moved to ' .. common.tilde(to))
  lsp.offer_save(changed)
  return true
end

---@param target? string
function rename.rename_file(target)
  local path = common.current_file()
  if not path then return end
  local opts = { prompt = 'Rename to: ', default = vim.fs.basename(path) }
  common.input(target, opts, function(name)
    rename.rename(path, common.absolute(name, vim.fs.dirname(path)))
  end)
end

---@param target? string
function rename.move(target)
  local path = common.current_file()
  if not path then return end
  common.input(target, {
    prompt = 'Move to directory (relative to cwd): ',
    completion = 'dir',
  }, function(folder)
    rename.rename(path, vim.fs.joinpath(folder, vim.fs.basename(path)))
  end)
end

---@param target? string
function rename.move_as(target)
  local path = common.current_file()
  if not path then return end
  common.input(target, {
    prompt = 'Move to (path, or directory ending in /): ',
    default = vim.fs.relpath(vim.fn.getcwd(), path) or path,
    completion = 'file',
  }, function(to)
    if vim.endswith(to, '/') then to = to .. vim.fs.basename(path) end
    rename.rename(path, to)
  end)
end

return rename
