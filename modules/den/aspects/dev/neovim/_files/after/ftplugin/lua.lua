require('devastion.utils').map('n', 'gK', function()
  local word = vim.fn.matchstr(
    vim.api.nvim_get_current_line(),
    ([[[A-Za-z0-9_.]*\%%%dc[A-Za-z0-9_.]*]]):format(vim.fn.col('.'))
  )
  local option = word:match('^vim%.[bwg]?o%.([%w_]+)')
    or word:match('^vim%.opt[%w_]*%.([%w_]+)')
  local name = option and ("'%s'"):format(option)
    or word
      :gsub('^vim%.api%.', '')
      :gsub('^vim%.fn%.', '')
      :gsub('^vim%.uv%.', 'uv.')
  for _, tag in ipairs({ name .. '()', name }) do
    if vim.list_contains(vim.fn.getcompletion(tag, 'help'), tag) then
      return vim.cmd.help(tag)
    end
  end
  vim.cmd.normal({ 'K', bang = true })
end, 'Help for name under cursor', { buf = 0 })
