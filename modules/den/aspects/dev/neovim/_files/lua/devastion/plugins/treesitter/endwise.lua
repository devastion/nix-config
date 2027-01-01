local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'nvim-treesitter-endwise' }, function()
  local endwise = require('nvim-treesitter.endwise')
  local directives = vim.treesitter.query.list_directives()
  if
    not (
      util.expect('nvim-treesitter-endwise attach', endwise.attach, 'function')
      and util.expect(
        'the endwise! directive',
        vim.list_contains(directives, 'endwise!') or nil,
        'boolean'
      )
    )
  then
    return
  end
  vim.treesitter.query.add_directive(
    'endwise!',
    function(match, _, _, predicate, metadata)
      local suffix = match[predicate[3]]
      metadata.endwise_end_text = predicate[2]
      metadata.endwise_end_suffix = suffix and suffix[#suffix]
      metadata.endwise_end_node_type = predicate[4]
      metadata.endwise_shiftcount = predicate[5] or 1
      metadata.endwise_end_suffix_pattern = predicate[6] or '^.*$'
    end,
    { force = true }
  )
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    endwise.attach(buf)
  end
end)
lazy.on('nvim-treesitter-endwise', 'InsertEnter', load)
