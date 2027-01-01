require('file-operations.config').setup({
  is_secret = require('devastion.utils.secret').is_secret,
  on_secret_copy = function(buf)
    vim.b[buf].secret = true
  end,
})
