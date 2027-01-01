local shared = require('devastion.utils.float')
local map = require('devastion.utils').map

---@class devastion.float.Options
---@field size? number

---@class devastion.float.Item
---@field buf integer
---@field win integer
---@field config fun(): vim.api.keyset.win_config

local floats = {} ---@type table<string, devastion.float.Item>

local function hide()
  for _, item in pairs(floats) do
    if vim.api.nvim_win_is_valid(item.win) then
      vim.api.nvim_win_hide(item.win)
    end
  end
end

---@param item devastion.float.Item
local function show(item)
  item.win = vim.api.nvim_open_win(item.buf, true, item.config())
  shared.watch(item.win, item.config)
end

---@param name string
---@param command string[]
---@param opts? devastion.float.Options
local function toggle(name, command, opts)
  local item = floats[name]
  local visible = item
    and vim.api.nvim_win_is_valid(item.win)
    and vim.api.nvim_win_get_tabpage(item.win)
      == vim.api.nvim_get_current_tabpage()
  hide()
  if visible then return end
  shared.only('terminal', hide)
  if item then
    show(item)
    vim.cmd.startinsert()
    return
  end

  local size = opts and opts.size or 0.8
  local function config()
    local geometry = shared.geometry(function(columns, rows)
      return math.floor(columns * size), math.floor(rows * size)
    end)
    return vim.tbl_extend('error', geometry, {
      style = 'minimal',
      title = (' %s '):format(name),
      title_pos = 'center',
    })
  end
  local buf = vim.api.nvim_create_buf(false, true)
  item = { buf = buf, win = -1, config = config }
  show(item)
  floats[name] = item
  map('n', 'q', hide, 'Hide window', { buf = buf })
  map('n', 'gf', function()
    shared.open_file(hide)
  end, 'Open file under cursor', { buf = buf })
  vim.fn.jobstart(command, {
    term = true,
    on_exit = function()
      floats[name] = nil
      if vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_buf_delete(buf, { force = true })
      end
      vim.cmd.checktime()
    end,
  })
  vim.cmd.startinsert()
end

for _, lhs in ipairs({ '<C-/>', '<C-_>' }) do
  map({ 'n', 't' }, lhs, function()
    toggle('Terminal', { vim.uv.os_get_passwd().shell })
  end, 'Toggle floating terminal')
end
map('n', '<leader>gg', function()
  toggle('Lazygit', { 'lazygit' }, { size = 0.9 })
end, 'Lazygit')
