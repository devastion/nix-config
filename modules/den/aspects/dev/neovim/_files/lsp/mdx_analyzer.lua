---@type vim.lsp.Config
return {
  cmd = { 'mdx-language-server', '--stdio' },
  filetypes = { 'mdx' },
  root_markers = { 'package.json' },
  capabilities = {
    workspace = { didChangeWatchedFiles = { dynamicRegistration = false } },
  },
  init_options = { typescript = { tsdk = vim.env.NVIM_TSDK } },
}
