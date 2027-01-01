local float = {}

local closers = {} ---@type table<string, fun()>

---@param name string
---@param close fun()
function float.only(name, close)
  closers[name] = close
  for other, run in pairs(closers) do
    if other ~= name then run() end
  end
end

---@param close fun()
function float.open_file(close)
  local name = vim.fn.expand('<cfile>')
  local file = vim.fn.findfile(name)
  if file == '' then
    vim.notify('No such file: ' .. name, vim.log.levels.WARN)
    return
  end
  file = vim.fs.abspath(file)
  close()
  vim.cmd.edit({ args = { file }, magic = { file = false } })
end

---@return boolean
function float.bordered()
  return not vim.list_contains({ '', 'none' }, vim.o.winborder)
end

---@param size fun(columns: integer, rows: integer): integer, integer
---@return vim.api.keyset.win_config
function float.geometry(size)
  local columns = vim.o.columns
  local rows = math.max(1, vim.o.lines - math.max(1, vim.o.cmdheight))
  local edge = float.bordered() and 2 or 0
  local width, height = size(columns, rows)
  width = math.max(1, math.min(width, columns - edge))
  height = math.max(1, math.min(height, rows - edge))
  return {
    relative = 'editor',
    row = math.max(0, math.floor((rows - height - edge) / 2)),
    col = math.max(0, math.floor((columns - width - edge) / 2)),
    width = width,
    height = height,
  }
end

---@param win integer
---@param geometry? fun(): vim.api.keyset.win_config
---@param render? fun()
function float.watch(win, geometry, render)
  local group = vim.api.nvim_create_augroup('agent.float', { clear = false })
  local resized = vim.api.nvim_create_autocmd('VimResized', {
    group = group,
    desc = 'Fit the window to the screen',
    callback = function()
      if not vim.api.nvim_win_is_valid(win) then return true end
      if geometry then vim.api.nvim_win_set_config(win, geometry()) end
      if render then render() end
    end,
  })
  vim.api.nvim_create_autocmd('WinClosed', {
    group = group,
    pattern = tostring(win),
    once = true,
    desc = 'Stop fitting the closed window',
    callback = function()
      pcall(vim.api.nvim_del_autocmd, resized)
    end,
  })
end

return float
