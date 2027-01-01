local secret = require('devastion.utils.secret')
local util = require('devastion.utils')

---@param buf integer
local function guard(buf)
  vim.b[buf].secret = true
  vim.bo[buf].undofile = false
  vim.bo[buf].swapfile = false
  vim.bo[buf].modeline = false
  if vim.o.shada ~= '' then
    pcall(vim.cmd.wshada)
    vim.o.shada = ''
    vim.schedule(function()
      util.warn(
        'A secret file is open: marks, history and recent files are not saved until you restart Neovim'
      )
    end)
  end
end

local clipboard ---@type string?

local function sync_clipboard()
  if vim.fn.win_gettype() == 'autocmd' then return end
  if vim.b.secret and not clipboard then
    clipboard = vim.o.clipboard
    vim.o.clipboard = ''
  elseif not vim.b.secret and clipboard then
    vim.o.clipboard = clipboard
    clipboard = nil
  end
end

local group = util.group('secret')
vim.api.nvim_create_autocmd(
  { 'BufReadPre', 'BufNewFile', 'BufFilePost', 'BufEnter', 'BufNew' },
  {
    group = group,
    desc = 'Keep secret files out of history and the clipboard',
    callback = function(ev)
      if not vim.api.nvim_buf_is_loaded(ev.buf) then return end
      if secret.is_secret(ev.buf) then guard(ev.buf) end
      sync_clipboard()
    end,
  }
)
vim.api.nvim_create_autocmd('SafeState', {
  group = group,
  desc = 'Check the clipboard again before the next key',
  callback = sync_clipboard,
})
