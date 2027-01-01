---@param mode string|string[]
---@param lhs string
---@param rhs string|function
---@param desc string
local function map(mode, lhs, rhs, desc)
  vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end

---@param action string
---@param ... any
---@return fun()
local function agent(action, ...)
  local arguments = { ... }
  return function()
    require('agent')[action](unpack(arguments))
  end
end

map({ 'n', 't', 'i', 'x' }, '<C-.>', agent('toggle'), 'Toggle agent')
for lhs, item in pairs({
  a = { 'toggle', 'Toggle agent' },
  ['|'] = { 'layout', 'Switch agent layout' },
  m = { 'model', 'Switch model' },
  ss = { 'select', 'Select agent' },
  sn = { 'new', 'New agent' },
  sN = { 'new_in', 'New agent in a directory' },
  sc = { 'continue', 'Continue the last conversation' },
  sr = { 'resume', 'Resume a conversation' },
  so = { 'open_session', 'Open a conversation by ID' },
  sl = { 'label', 'Label agent' },
  sx = { 'close', 'Close agent' },
  f = { 'send_file', 'Send file' },
  d = { 'send_line_diagnostics', 'Send line diagnostics' },
  q = { 'send_quickfix', 'Send quickfix list' },
  p = { 'send_prompt', 'Send prompt' },
  F = { 'pick_files', 'Insert a project file' },
  w = { 'pick_words', 'Insert a word from the output' },
  b = { 'context', 'Share file as context' },
  e = { 'draft', 'Review the context draft' },
}) do
  map('n', '<leader>a' .. lhs, agent(item[1]), item[2])
end
map('x', '<leader>av', agent('send_visual'), 'Send selection')
map('x', '<leader>ap', agent('send_prompt'), 'Send prompt')
map('x', '<leader>ab', ':Agent context<CR>', 'Share selection as context')

vim.api.nvim_create_user_command('Agent', function(opts)
  require('agent.command').run(opts)
end, {
  nargs = '*',
  bang = true,
  range = true,
  complete = function(...)
    return require('agent.command').complete(...)
  end,
  desc = 'Run agent actions',
})
