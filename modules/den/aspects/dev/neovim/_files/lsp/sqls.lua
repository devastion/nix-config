---@type vim.lsp.Config
return {
  cmd = { 'sqls' },
  filetypes = { 'sql', 'mysql' },
  root_markers = { 'config.yml' },
  handlers = {
    ['window/showMessage'] = function(err, result, ctx)
      if result.message == 'no database connection' then return end
      return vim.lsp.handlers['window/showMessage'](err, result, ctx)
    end,
  },
}
