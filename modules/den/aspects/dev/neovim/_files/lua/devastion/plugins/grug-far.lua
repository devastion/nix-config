local lazy = require('devastion.utils.lazy')
local secret = require('devastion.utils.secret')
local util = require('devastion.utils')

local load = lazy.load({ 'grug-far.nvim' }, function()
  require('grug-far').setup({
    transient = true,
    engines = {
      ripgrep = {
        extraArgs = '--iglob=!' .. table.concat(secret.globs, ' --iglob=!'),
      },
    },
  })
end)

---@param mode string
---@param open string
---@param desc string
local function map(mode, open, desc)
  util.map(mode, '<leader>cr', function()
    load()
    local private = secret.matches(vim.fn.getcwd() .. '/file')
    require('grug-far')[open](
      private and { engines = { ripgrep = { extraArgs = '--iglob=!**' } } }
        or {}
    )
  end, desc)
end

map('n', 'open', 'Search and replace')
map('x', 'with_visual_selection', 'Search and replace selection')

return load
