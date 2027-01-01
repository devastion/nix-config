local load = require('devastion.utils.lazy').load({ 'SchemaStore.nvim' })

---@type vim.lsp.Config
return {
  cmd = { 'yaml-language-server', '--stdio' },
  filetypes = {
    'yaml',
    'yaml.docker-compose',
  },
  root_markers = { '.git' },
  settings = {
    redhat = { telemetry = { enabled = false } },
    yaml = {
      format = { enable = true },
      schemaStore = { enable = false, url = '' },
    },
  },
  before_init = function(_, config)
    load()
    config.settings.yaml.schemas = require('schemastore').yaml.schemas()
  end,
  on_init = function(client)
    client.server_capabilities.documentFormattingProvider = true
  end,
}
