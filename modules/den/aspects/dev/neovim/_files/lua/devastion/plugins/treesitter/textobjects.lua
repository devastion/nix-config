local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'nvim-treesitter-textobjects' })
local modes = { 'n', 'x', 'o' }

---@return boolean
local function has_parser()
  return vim.treesitter.get_parser(0, nil, { error = false }) ~= nil
end

---@param action string
---@param query string|string[]
---@return fun()
local function move(action, query)
  return function()
    load()
    if not has_parser() then return end
    require('nvim-treesitter-textobjects.move')[action](query)
  end
end

for key, target in pairs({
  f = { '@function.outer', 'function' },
  c = { '@class.outer', 'class' },
  [','] = { '@parameter.inner', 'parameter' },
  o = { { '@conditional.outer', '@loop.outer' }, 'condition or loop' },
  k = { '@call.outer', 'call' },
  r = { '@return.outer', 'return' },
  ['@'] = { '@attribute.outer', 'attribute' },
}) do
  for bracket, direction in pairs({ [']'] = 'next', ['['] = 'previous' }) do
    local lhs = bracket .. key
    local go = move(('goto_%s_start'):format(direction), target[1])
    util.map(modes, lhs, function()
      if key == 'c' and vim.wo.diff then
        vim.cmd.normal({ vim.v.count1 .. lhs, bang = true })
        return
      end
      go()
    end, ('Go to %s %s'):format(direction, target[2]))
  end
end
for bracket, direction in pairs({ [']'] = 'next', ['['] = 'previous' }) do
  util.map(
    modes,
    bracket .. 'F',
    move(('goto_%s_end'):format(direction), '@function.outer'),
    ('Go to %s function end'):format(direction)
  )
end

for lhs, direction in pairs({ ['s>'] = 'next', ['s<'] = 'previous' }) do
  util.map('n', lhs, function()
    load()
    if not has_parser() then return end
    require('nvim-treesitter-textobjects.swap')['swap_' .. direction](
      '@parameter.inner'
    )
  end, ('Swap with %s parameter'):format(direction))
end

for lhs, action in pairs({
  [';'] = { 'repeat_last_move', 'Repeat last move' },
  [','] = { 'repeat_last_move_opposite', 'Repeat last move backward' },
}) do
  util.map(modes, lhs, function()
    load()
    local moves = require('nvim-treesitter-textobjects.repeatable_move')
    local last = moves.last_move
    if last and type(last.func) == 'function' and not has_parser() then
      return
    end
    moves[action[1]]()
  end, action[2])
end
for _, key in ipairs({ 'f', 'F', 't', 'T' }) do
  util.map(
    modes,
    key,
    function()
      load()
      local moves = require('nvim-treesitter-textobjects.repeatable_move')
      return moves[('builtin_%s_expr'):format(key)]()
    end,
    ('%s a character'):format(key:lower() == 'f' and 'Find' or 'Go till'),
    {
      expr = true,
    }
  )
end
