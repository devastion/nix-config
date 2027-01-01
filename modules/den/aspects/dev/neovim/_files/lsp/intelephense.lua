local licence = '/run/nix-secrets/secrets/licenses/intelephense'

---@type vim.lsp.Config
return {
  cmd = { 'intelephense', '--stdio' },
  filetypes = { 'php' },
  root_markers = { '.git', 'composer.json' },
  init_options = {
    globalStoragePath = vim.fn.stdpath('data'),
    licenceKey = vim.uv.fs_access(licence, 'R') and licence or nil,
  },
  settings = { intelephense = { telemetry = { enabled = false } } },
}
