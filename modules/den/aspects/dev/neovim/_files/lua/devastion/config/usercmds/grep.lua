local secret = require('devastion.utils.secret')

local globs = vim
  .iter(secret.globs)
  :map(function(glob)
    return vim.fn.shellescape('--iglob=!' .. glob)
  end)
  :join(' ')

vim.o.grepprg = 'rg --vimgrep --smart-case --hidden --glob=!.git ' .. globs

vim.api.nvim_create_autocmd('QuickFixCmdPost', {
  group = require('devastion.utils').group('grep'),
  pattern = 'grep',
  desc = 'Drop matches in secret files that the globs miss',
  callback = function()
    local items = vim.fn.getqflist()
    local public = vim.tbl_filter(function(item)
      return not secret.matches(vim.api.nvim_buf_get_name(item.bufnr))
    end, items)
    if #public == #items then return end
    if #public == 0 then public = { { text = 'Only secret files match' } } end
    vim.fn.setqflist({}, 'r', { items = public })
  end,
})

vim.api.nvim_create_user_command('Grep', function(args)
  vim.cmd.grep({
    args = { args.args },
    bang = true,
    mods = { silent = true },
    magic = { file = false, bar = false },
  })
end, {
  nargs = '+',
  complete = 'file',
  desc = 'Search into the quickfix list without jumping',
})
