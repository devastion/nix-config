local lazy = require('devastion.utils.lazy')

---@param captures { a: string|string[], i: string|string[] }
---@param fallback? table
---@return fun(...): table
local function treesitter(captures, fallback)
  return function(...)
    local find = require('mini.ai').gen_spec.treesitter(captures)
    local ok, regions = pcall(find, ...)
    return ok and regions or fallback or {}
  end
end

---@param name string
---@param fallback? table
---@return fun(...): table
local function node(name, fallback)
  return treesitter({
    a = ('@%s.outer'):format(name),
    i = ('@%s.inner'):format(name),
  }, fallback)
end

lazy.later(lazy.load({ 'mini.nvim', 'nvim-treesitter-textobjects' }, function()
  local ai = require('mini.ai')
  local call = ai.gen_spec.function_call()
  ai.setup({
    custom_textobjects = {
      f = node('function', call),
      a = node('parameter', ai.gen_spec.argument()),
      c = node('class'),
      d = treesitter({ a = '@declaration.outer', i = '@declaration.outer' }),
      x = node('attribute'),
      o = treesitter({
        a = { '@conditional.outer', '@loop.outer' },
        i = { '@conditional.inner', '@loop.inner' },
      }),
      u = node('call', call),
    },
    mappings = {
      around_next = 'aN',
      inside_next = 'iN',
      around_last = 'aL',
      inside_last = 'iL',
    },
  })
end))
