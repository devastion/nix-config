-- Based on nvim-lspconfig (Apache-2.0).

local toolchain = require('devastion.utils.toolchain')

---@param root string?
---@return boolean
local function is_type_aware(root)
  if not root then return false end
  local installed = vim.fn.executable('tsgolint') == 1
    or vim.fn.executable(root .. '/node_modules/.bin/tsgolint') == 1
  local config = root .. '/.oxlintrc.json'
  return installed
    and vim.uv.fs_stat(config) ~= nil
    and vim.fn.readblob(config):find('typescript', 1, true) ~= nil
end

---@param name string
---@param folder string
---@return boolean
local function uses_oxlint(name, folder)
  local is_manifest = vim.list_contains(toolchain.manifests, name)
  if not is_manifest and name ~= 'vite.config.ts' then return false end
  local text = vim.fn.readblob(vim.fs.joinpath(folder, name))
  local vite_plus = text:find('vite-plus', 1, true) ~= nil
  if is_manifest then
    return vite_plus or text:find('oxlint', 1, true) ~= nil
  end
  return vite_plus and text:find('lint:', 1, true) ~= nil
end

---@type vim.lsp.Config
return {
  cmd = function(dispatchers, config)
    local root = config.root_dir
    local vite_plus = root and toolchain.uses_vite_plus(root)
    return vim.lsp.rpc.start(
      vite_plus and { 'vp', 'lint', '--lsp' } or { 'oxlint', '--lsp' },
      dispatchers,
      { cwd = root }
    )
  end,
  filetypes = {
    'javascript',
    'javascriptreact',
    'typescript',
    'typescriptreact',
    'vue',
    'svelte',
    'astro',
  },
  root_dir = function(buf, on_dir)
    local path = vim.api.nvim_buf_get_name(buf)
    local root = vim.fs.root(path, {
      { '.oxlintrc.json', '.oxlintrc.jsonc', 'oxlint.config.ts' },
    }) or vim.fs.root(path, uses_oxlint)
    if root then on_dir(root) end
  end,
  before_init = function(params, config)
    local settings = config.settings or {}
    if settings.typeAware == nil and is_type_aware(config.root_dir) then
      settings = vim.tbl_extend('force', settings, { typeAware = true })
    end
    local options = config.init_options or {}
    options.settings = vim.tbl_extend('force', options.settings or {}, settings)
    params.initializationOptions = options
  end,
}
