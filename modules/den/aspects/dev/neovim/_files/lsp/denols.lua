-- Based on nvim-lspconfig (Apache-2.0).

---@param client vim.lsp.Client
---@param uri string
local function load_document(client, uri)
  local params = { textDocument = { uri = uri } }
  local response = client:request_sync('deno/virtualTextDocument', params)
  local buf = vim.uri.to_buf(uri)
  local empty =
    vim.deep_equal(vim.api.nvim_buf_get_lines(buf, 0, -1, false), {})
  if not response or not response.result or not empty then return end
  local lines = vim.split(response.result, '\n')
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].readonly = true
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = false
  vim.lsp.buf_attach_client(buf, client.id)
end

---@type lsp.Handler
local function open_documents(err, result, ctx)
  if not result or vim.tbl_isempty(result) then return end
  local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
  for _, location in pairs(result) do
    local uri = location.uri or location.targetUri
    if uri:find('^deno:') then
      load_document(client, uri)
      location.uri, location.targetUri = uri, uri
    end
  end
  vim.lsp.handlers[ctx.method](err, result, ctx)
end

---@type vim.lsp.Config
return {
  cmd = { 'deno', 'lsp' },
  cmd_env = { NO_COLOR = true },
  filetypes = {
    'javascript',
    'javascriptreact',
    'typescript',
    'typescriptreact',
  },
  root_dir = function(buf, on_dir)
    local config = vim.fs.root(buf, { 'deno.json', 'deno.jsonc' })
    local lock = vim.fs.root(buf, 'deno.lock')
    local project =
      vim.fs.root(buf, { { 'deno.lock', 'deno.json', 'deno.jsonc' }, '.git' })
    if
      (lock and (not project or #lock > #project))
      or (config and (not project or #config >= #project))
    then
      on_dir(project or lock or config)
    end
  end,
  settings = {
    deno = {
      enable = true,
      suggest = { imports = { hosts = { ['https://deno.land'] = true } } },
    },
  },
  handlers = {
    ['textDocument/definition'] = open_documents,
    ['textDocument/references'] = open_documents,
    ['textDocument/typeDefinition'] = open_documents,
  },
}
