local map = require('devastion.utils').map

local directions = {
  h = { name = 'left', flag = '-L', edge = 'pane_at_left' },
  j = { name = 'down', flag = '-D', edge = 'pane_at_bottom' },
  k = { name = 'up', flag = '-U', edge = 'pane_at_top' },
  l = { name = 'right', flag = '-R', edge = 'pane_at_right' },
}
local pane = vim.env.TMUX_PANE

---@param key 'h'|'j'|'k'|'l'
local function move(key)
  local win = vim.api.nvim_get_current_win()
  vim.cmd.wincmd(key)
  if win ~= vim.api.nvim_get_current_win() then return end
  local direction = directions[key]
  if not pane then return end
  local inside = ('#{?%s,0,1}'):format(direction.edge)
  local command = ('select-pane -t %s %s'):format(pane, direction.flag)
  vim.system({ 'tmux', 'if-shell', '-F', '-t', pane, inside, command })
end

for key, direction in pairs(directions) do
  local lhs, desc = ('<C-%s>'):format(key), 'Window ' .. direction.name
  map('n', lhs, function()
    move(key)
  end, desc)
  map('t', lhs, function()
    if vim.api.nvim_win_get_config(0).relative ~= '' then
      vim.api.nvim_feedkeys(vim.keycode(lhs), 'in', false)
    else
      move(key)
    end
  end, desc)
end

if pane and not vim.env.NVIM then
  vim.api.nvim_create_autocmd(
    { 'UIEnter', 'VimResume', 'VimSuspend', 'VimLeavePre' },
    {
      group = require('devastion.utils').group('splits'),
      desc = 'Tell tmux whether Neovim runs in this pane',
      callback = function(ev)
        local set = ev.event == 'UIEnter' or ev.event == 'VimResume'
        local command = { 'tmux', 'set-option', '-pt', pane, '@is-vim', '1' }
        if not set then
          command = { 'tmux', 'set-option', '-put', pane, '@is-vim' }
        end
        local process = vim.system(command)
        if not set then process:wait(2000) end
      end,
    }
  )
end
