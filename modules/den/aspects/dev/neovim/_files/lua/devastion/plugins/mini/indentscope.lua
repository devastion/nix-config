local lazy = require('devastion.utils.lazy')
local toggle = require('devastion.utils.toggle')

lazy.later(lazy.load({ 'mini.nvim' }, function()
  local indentscope = require('mini.indentscope')
  indentscope.setup({
    draw = {
      delay = 50,
      animation = indentscope.gen_animation.none(),
      predicate = function(scope)
        return vim.api.nvim_buf_is_valid(scope.buf_id)
          and vim.bo[scope.buf_id].buftype == ''
          and not scope.body.is_incomplete
      end,
    },
    options = { try_as_border = true },
    mappings = { goto_top = '[g', goto_bottom = ']g' },
  })
end))

toggle.map('i', 'indent scope (buffer)', function()
  local on = vim.b.miniindentscope_disable == true
  vim.b.miniindentscope_disable = not on
  return on
end)
