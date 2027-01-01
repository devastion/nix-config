local lazy = require('devastion.utils.lazy')
local toggle = require('devastion.utils.toggle')
local util = require('devastion.utils')

---@param buf integer
local function set_keys(buf)
  local gitsigns = require('gitsigns')

  ---@param mode string|string[]
  ---@param lhs string
  ---@param desc string
  ---@param action string
  ---@param ... any
  local function map(mode, lhs, desc, action, ...)
    local arguments = { ... }
    util.map(mode, lhs, function()
      gitsigns[action](unpack(vim.deepcopy(arguments)))
    end, desc, { buf = buf })
  end

  map('n', ']h', 'Next hunk', 'nav_hunk', 'next')
  map('n', '[h', 'Previous hunk', 'nav_hunk', 'prev')
  local staged = { target = 'staged' }
  map('n', ']H', 'Next staged hunk', 'nav_hunk', 'next', staged)
  map('n', '[H', 'Previous staged hunk', 'nav_hunk', 'prev', staged)
  map({ 'o', 'x' }, 'ih', 'Inside hunk', 'select_hunk')
  map('n', '<leader>ga', 'Stage file', 'stage_buffer')
  map('n', '<leader>gr', 'Unstage file', 'reset_buffer_index')
  map('n', '<leader>ghs', 'Stage or unstage hunk', 'stage_hunk')
  map('n', '<leader>ghr', 'Reset hunk', 'reset_hunk')
  map('n', '<leader>ghp', 'Preview hunk', 'preview_hunk')
  map('n', '<leader>ghi', 'Preview hunk inline', 'preview_hunk_inline')
  map('n', '<leader>ghq', 'Hunks to quickfix (repo)', 'setqflist', 'all')
  map('n', '<leader>ghb', 'Blame line', 'blame_line', { full = true })
  map('n', '<leader>ghd', 'Diff file against HEAD', 'diffthis', 'HEAD')
  for key, name in pairs({ s = 'stage', r = 'reset' }) do
    util.map('x', '<leader>gh' .. key, function()
      gitsigns[name .. '_hunk']({ vim.fn.line('.'), vim.fn.line('v') })
    end, name:gsub('^%l', string.upper) .. ' selected lines', { buf = buf })
  end
  util.map('n', '<leader>ghR', function()
    local prompt = ('Discard all unstaged changes in %s?'):format(
      vim.fn.expand('%:t')
    )
    if vim.fn.confirm(prompt, '&Yes\n&No', 2) == 1 then
      gitsigns.reset_buffer()
    end
  end, 'Reset file', { buf = buf })
end

local load = lazy.load({ 'gitsigns.nvim' }, function()
  require('gitsigns').setup({
    attach_to_untracked = true,
    signs = { untracked = { text = '' } },
    on_attach = set_keys,
  })
end)
lazy.later(load)
for key, item in pairs({
  g = { 'git signs', 'toggle_signs' },
  B = { 'git line blame', 'toggle_current_line_blame' },
  W = { 'git word diff', 'toggle_word_diff' },
}) do
  toggle.map(key, item[1], function()
    load()
    return require('gitsigns')[item[2]]()
  end)
end
