local toggle = require('devastion.utils.toggle')
local util = require('devastion.utils')

---@param name string
---@return fun(): boolean
local function option(name)
  return function()
    local on = not vim.wo[name]
    vim.wo[0][0][name] = on
    return on
  end
end

---@param module string
---@return fun(): boolean
local function per_buffer(module)
  return function()
    local filter = { bufnr = vim.api.nvim_get_current_buf() }
    local on = not require(module).is_enabled(filter)
    require(module).enable(on, filter)
    return on
  end
end

---@return boolean?
local function highlighting()
  local buf = vim.api.nvim_get_current_buf()
  local on = vim.treesitter.highlighter.active[buf] == nil
  if pcall(on and vim.treesitter.start or vim.treesitter.stop, buf) then
    return on
  end
  util.warn('No parser for this filetype')
end

local virtual_text ---@type boolean|vim.diagnostic.Opts.VirtualText?

---@return boolean
local function virtual_lines()
  local config = vim.diagnostic.config() or {}
  local on = not config.virtual_lines
  if on then virtual_text = config.virtual_text end
  vim.diagnostic.config({
    virtual_lines = on and { current_line = true },
    virtual_text = not on and virtual_text,
  })
  return on
end

for key, item in pairs({
  C = { 'cursor line', option('cursorline') },
  X = { 'cursor column', option('cursorcolumn') },
  n = { 'line numbers', option('number') },
  r = { 'relative numbers', option('relativenumber') },
  s = { 'spell checking', option('spell') },
  w = { 'line wrapping', option('wrap') },
  ['.'] = { 'whitespace marks', option('list') },
  c = { 'code lenses (buffer)', per_buffer('vim.lsp.codelens') },
  h = { 'inlay hints (buffer)', per_buffer('vim.lsp.inlay_hint') },
  d = { 'diagnostics (buffer)', per_buffer('vim.diagnostic') },
  v = { 'diagnostic lines', virtual_lines },
  t = { 'syntax tree highlighting (buffer)', highlighting },
}) do
  toggle.map(key, item[1], item[2])
end

util.map('n', '<leader>xq', function()
  local open = vim.fn.getqflist({ winid = 0 }).winid ~= 0
  vim.cmd(open and 'cclose' or 'copen')
end, 'Toggle quickfix list')
