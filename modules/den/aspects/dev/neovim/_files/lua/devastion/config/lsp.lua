local lazy = require('devastion.utils.lazy')
local secret = require('devastion.utils.secret')
local util = require('devastion.utils')

local group = util.group('lsp')

---@param name string
---@return boolean
local function configure(name)
  local config = vim.lsp.config[name] --[[@as vim.lsp.Config]]
  local command = config.cmd
  if type(command) == 'table' and vim.fn.executable(command[1]) ~= 1 then
    return false
  end
  local root_dir, markers = config.root_dir, config.root_markers
  vim.lsp.config(name, {
    root_dir = function(buf, on_dir)
      if secret.is_secret(buf) then return end
      if type(root_dir) == 'function' then return root_dir(buf, on_dir) end
      on_dir(markers and vim.fs.root(buf, markers) or nil)
    end,
  })
  return true
end

local function load()
  vim.lsp.config('*', {
    capabilities = {
      workspace = {
        fileOperations = {
          willCreate = true,
          didCreate = true,
          willRename = true,
          didRename = true,
          willDelete = true,
          didDelete = true,
        },
      },
    },
  })
  local names = {} ---@type string[]
  for file in vim.fs.dir(vim.fn.stdpath('config') .. '/lsp') do
    names[#names + 1] = file:match('^(.+)%.lua$')
  end
  for _, name in ipairs(names) do
    local ok, found = pcall(configure, name)
    if not ok then
      vim.notify(('lsp/%s: %s'):format(name, found), vim.log.levels.ERROR)
    elseif found then
      vim.lsp.enable(name)
    end
  end
end
lazy.on_file('lsp', load)

---@param picker string
---@return fun()
local function pick(picker)
  return function()
    require('devastion.plugins.fzf').pick('lsp_' .. picker)
  end
end

vim.api.nvim_create_autocmd('LspAttach', {
  group = group,
  desc = 'Set up keys and features of a language server',
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))

    ---@param lhs string
    ---@param rhs string|function
    ---@param desc string
    local function map(lhs, rhs, desc)
      util.map('n', lhs, rhs, desc, { buf = ev.buf })
    end
    map('gd', vim.lsp.buf.definition, 'Go to definition')
    map('grd', pick('definitions'), 'Definitions')
    map('grD', pick('declarations'), 'Declarations')
    map('grt', pick('typedefs'), 'Type definitions')
    map('gri', pick('implementations'), 'Implementations')
    map('grr', pick('references'), 'References')
    map('grI', pick('incoming_calls'), 'Incoming calls')
    map('grO', pick('outgoing_calls'), 'Outgoing calls')
    map('gO', pick('document_symbols'), 'Document symbols')
    map('grX', function()
      vim.lsp.codelens.enable(true, { bufnr = ev.buf })
    end, 'Show code lenses')
    map('<leader>cs', vim.lsp.buf.signature_help, 'Signature help')

    if client:supports_method('textDocument/foldingRange', ev.buf) then
      for _, win in ipairs(vim.fn.win_findbuf(ev.buf)) do
        vim.wo[win][0].foldexpr = 'v:lua.vim.lsp.foldexpr()'
      end
    end
    if client:supports_method('textDocument/linkedEditingRange', ev.buf) then
      vim.lsp.linked_editing_range.enable(true, { client_id = client.id })
    end
  end,
})

vim.api.nvim_create_autocmd('BufFilePost', {
  group = group,
  desc = 'Detach language servers from a file that became secret',
  callback = function(ev)
    if not secret.is_secret(ev.buf) then return end
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = ev.buf })) do
      vim.lsp.buf_detach_client(ev.buf, client.id)
    end
  end,
})
