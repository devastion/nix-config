local common = {}

---@param message string
function common.fail(message)
  vim.notify(message, vim.log.levels.ERROR)
end

---@param message string
function common.warn(message)
  vim.notify(message, vim.log.levels.WARN)
end

---@return string?
function common.current_file()
  local path = vim.api.nvim_buf_get_name(0)
  if path ~= '' and vim.list_contains({ '', 'acwrite' }, vim.bo.buftype) then
    return path
  end
  common.warn('This buffer has no file')
end

---@param path string
---@return string
function common.tilde(path)
  return vim.fn.fnamemodify(path, ':~')
end

---@param path string
---@param cwd? string
---@return string
function common.absolute(path, cwd)
  return vim.fs.normalize(vim.fs.abspath(path, { cwd = cwd }), { plain = true })
end

---@param path string
---@return boolean
function common.encrypted(path)
  return vim.list_contains({ 'gpg', 'pgp', 'asc' }, vim.fs.ext(path):lower())
end

---@param dir string
---@return boolean
function common.mkdir(dir)
  local ok, err = pcall(vim.fn.mkdir, dir, 'p')
  if not ok then common.fail(('Could not create %s: %s'):format(dir, err)) end
  return ok
end

---@param path string
function common.edit(path)
  vim.cmd.edit(vim.fn.fnameescape(path))
end

---@param command string[]
---@param on_exit? fun(result: vim.SystemCompleted)
---@return vim.SystemObj?
function common.run(command, on_exit)
  local ok, process = pcall(vim.system, command, { text = true }, on_exit)
  return ok and process or nil
end

---@return string
function common.buffer_dir()
  local path = vim.api.nvim_buf_get_name(0)
  local is_file = path ~= ''
    and vim.list_contains({ '', 'acwrite' }, vim.bo.buftype)
  return is_file and vim.fs.dirname(path) or vim.fn.getcwd()
end

---@param lead string
---@param dir string
---@param kind 'file'|'dir'
---@return string[]
function common.complete(lead, dir, kind)
  local folder, start = lead:match('^(.*/)([^/]*)$')
  folder, start = folder or '', start or lead
  local root = common.absolute(folder == '' and '.' or folder, dir)
  local found = {}
  for name in vim.fs.dir(root) do
    local hidden = vim.startswith(name, '.') and not vim.startswith(start, '.')
    if vim.startswith(name, start) and not hidden then
      local is_dir = vim.fn.isdirectory(vim.fs.joinpath(root, name)) == 1
      if is_dir or kind == 'file' then
        found[#found + 1] = folder .. name .. (is_dir and '/' or '')
      end
    end
  end
  table.sort(found)
  return found
end

---@param value? string
---@param opts { prompt: string, default?: string, completion?: string }
---@param on_confirm fun(value: string)
function common.input(value, opts, on_confirm)
  if value and value ~= '' then return on_confirm(value) end
  vim.ui.input(opts, function(answer)
    if answer and answer ~= '' then on_confirm(answer) end
  end)
end

return common
