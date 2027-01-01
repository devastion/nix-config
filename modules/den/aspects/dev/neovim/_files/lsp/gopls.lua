-- Based on nvim-lspconfig (Apache-2.0).

local libraries = {} ---@type table<string, string>

---@param variable string
---@param suffix string
local function find_library(variable, suffix)
  if libraries[variable] then return end
  vim.system({ 'go', 'env', variable }, { text = true }, function(result)
    local folder = vim.trim(result.stdout or '')
    if result.code == 0 and folder ~= '' then
      libraries[variable] = folder .. suffix
      return
    end
    vim.schedule(function()
      local message = 'gopls: "go env %s" failed: %s'
      vim.notify(message:format(variable, result.stderr))
    end)
  end)
end

---@type vim.lsp.Config
return {
  cmd = { 'gopls' },
  filetypes = { 'go', 'gomod', 'gowork', 'gotmpl' },
  root_dir = function(buf, on_dir)
    local path = vim.api.nvim_buf_get_name(buf)
    find_library('GOMODCACHE', '')
    find_library('GOROOT', '/src')
    for _, folder in pairs(libraries) do
      local clients = vim.lsp.get_clients({ name = 'gopls' })
      if vim.startswith(path, folder) and #clients > 0 then
        return on_dir(clients[#clients].config.root_dir)
      end
    end
    on_dir(vim.fs.root(path, { 'go.work', 'go.mod', '.git' }))
  end,
  settings = {
    gopls = { gofumpt = true, semanticTokens = true, staticcheck = true },
  },
}
