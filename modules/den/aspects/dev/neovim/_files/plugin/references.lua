local util = require('devastion.utils')

local group = util.group('jumps')
local name = 'nvim.lsp.references'

---@return { [1]: integer, [2]: integer }[] places
---@return integer? current
local function references()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local places, current = {}, nil ---@type table[], integer?
  local namespace = vim.api.nvim_get_namespaces()[name]
  if not namespace then return places end
  local marks =
    vim.api.nvim_buf_get_extmarks(0, namespace, 0, -1, { details = true })
  for _, mark in ipairs(marks) do
    local place, last = { mark[2] + 1, mark[3] }, places[#places]
    if not vim.deep_equal(place, last) then places[#places + 1] = place end
    if place[1] == row and place[2] <= col and col < mark[4].end_col then
      current = #places
    end
  end
  return places, current
end

vim.api.nvim_create_autocmd('LspAttach', {
  group = group,
  once = true,
  desc = 'Check that Neovim still marks references in the namespace read here',
  callback = function(ev)
    local encoding = vim.lsp.get_client_by_id(ev.data.client_id).offset_encoding
    vim.lsp.util.buf_highlight_references(ev.buf, {}, encoding)
    util.expect(
      'the ' .. name .. ' namespace',
      vim.api.nvim_get_namespaces()[name],
      'number'
    )
  end,
})
vim.api.nvim_create_autocmd('CursorHold', {
  group = group,
  desc = 'Highlight other uses of the word under the cursor',
  callback = function(ev)
    local method = 'textDocument/documentHighlight'
    local clients = vim.lsp.get_clients({ bufnr = ev.buf, method = method })
    if #clients == 0 or select(2, references()) then return end
    vim.lsp.buf.document_highlight()
  end,
})
vim.api.nvim_create_autocmd(
  { 'CursorMoved', 'InsertEnter', 'TextChanged', 'BufLeave' },
  {
    group = group,
    desc = 'Clear the highlighted uses',
    callback = function(ev)
      if ev.event == 'CursorMoved' and select(2, references()) then return end
      vim.lsp.buf.clear_references()
    end,
  }
)

for lhs, jump in pairs({
  [']]'] = { 1, 'Next reference' },
  ['[['] = { -1, 'Previous reference' },
}) do
  util.map('n', lhs, function()
    local places, current = references()
    if not current then
      vim.cmd.normal({ vim.v.count1 .. lhs, bang = true })
      return
    end
    local target = current + jump[1] * vim.v.count1
    vim.cmd.normal({ "m'", bang = true })
    vim.api.nvim_win_set_cursor(
      0,
      places[vim.fn.max({ 1, vim.fn.min({ target, #places }) })]
    )
    vim.cmd.normal({ 'zv', bang = true })
  end, jump[2])
end
