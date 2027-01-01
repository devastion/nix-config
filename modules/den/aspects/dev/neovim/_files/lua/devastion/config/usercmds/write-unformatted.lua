vim.api.nvim_create_user_command('W', function(args)
  local buf = vim.api.nvim_get_current_buf()
  vim.b[buf].skip_format = true
  local ok, err = pcall(vim.cmd.write, { args = args.fargs, bang = args.bang })
  vim.b[buf].skip_format = nil
  if not ok then error(err, 0) end
end, {
  bang = true,
  nargs = '?',
  complete = 'file',
  desc = 'Write without formatting',
})
