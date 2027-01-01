if not vim.b.did_ftplugin then
  vim.cmd.runtime({ 'ftplugin/markdown.vim', bang = true })
end
vim.cmd.runtime('after/ftplugin/markdown.lua')
