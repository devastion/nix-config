local util = {}

---@param mode string|string[]
---@param lhs string
---@param rhs string|function
---@param desc string
---@param opts? vim.keymap.set.Opts
function util.map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(
    mode,
    lhs,
    rhs,
    vim.tbl_extend('force', { desc = desc, silent = true }, opts or {})
  )
end

---@param name string
---@return integer
function util.group(name)
  return vim.api.nvim_create_augroup('devastion.' .. name, { clear = true })
end

---@param text string
function util.warn(text)
  vim.notify(text, vim.log.levels.WARN)
end

---@param name string
---@param value any
---@param kind type
---@return boolean
function util.expect(name, value, kind)
  if type(value) == kind then return true end
  local message = '%s: expected %s, got %s. What the config builds on it is off'
  vim.schedule(function()
    vim.notify_once(
      message:format(name, kind, type(value)),
      vim.log.levels.ERROR
    )
  end)
  return false
end

---@param folder string dotted path below `devastion`
---@return string[] names of every module in the folder and the folders below it
function util.modules(folder)
  local names = {} ---@type string[]
  local path = ('%s/lua/devastion/%s'):format(
    vim.fn.stdpath('config'),
    folder:gsub('%.', '/')
  )
  for file in vim.fs.dir(path, { depth = math.huge }) do
    local name = file:match('^(.+)%.lua$')
    if name then
      name = name:gsub('/init$', ''):gsub('/', '.')
      names[#names + 1] = ('devastion.%s.%s'):format(folder, name)
    end
  end
  table.sort(names)
  return names
end

---@param args vim.api.keyset.create_user_command.command_args
---@param change fun(lines: string[]): string[]
function util.replace_lines(args, change)
  local first, last = args.line1 - 1, args.line2
  local lines = vim.api.nvim_buf_get_lines(0, first, last, false)
  local new = change(lines)
  if not vim.deep_equal(lines, new) then
    vim.api.nvim_buf_set_lines(0, first, last, false, new)
  end
end

return util
