local secret = require('devastion.utils.secret')

require('agent.config').setup({
  is_secret = function(source)
    if type(source) == 'string' then return secret.matches(source) end
    return secret.is_secret(source)
  end,
  on_reveal = function(buf)
    vim.b[buf].secret = true
    vim.api.nvim_exec_autocmds('BufEnter', {
      group = 'devastion.secret',
      buf = buf,
    })
  end,
  on_open = function(name, close)
    require('devastion.utils.float').only(name, close)
  end,
})
