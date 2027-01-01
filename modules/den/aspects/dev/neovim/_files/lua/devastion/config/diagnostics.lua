local severity = vim.diagnostic.severity
local visible = { min = severity.WARN }

vim.diagnostic.config({
  severity_sort = true,
  underline = { severity = visible },
  virtual_text = { severity = visible, prefix = '' },
  signs = {
    text = {
      [severity.ERROR] = '',
      [severity.WARN] = '',
      [severity.INFO] = '󰋼',
      [severity.HINT] = '󰌶',
    },
    numhl = {
      [severity.ERROR] = 'DiagnosticSignError',
      [severity.WARN] = 'DiagnosticSignWarn',
      [severity.INFO] = 'DiagnosticSignInfo',
      [severity.HINT] = 'DiagnosticSignHint',
    },
  },
  float = {
    max_width = 80,
    max_height = 12,
    prefix = '',
    suffix = '',
    format = function(diagnostic)
      if not diagnostic.source then return diagnostic.message end
      local code = diagnostic.code and (' [%s]'):format(diagnostic.code) or ''
      return ('%s\n(%s)%s'):format(diagnostic.message, diagnostic.source, code)
    end,
  },
  jump = {
    on_jump = function(diagnostic, buf)
      if not diagnostic then return end
      vim.diagnostic.open_float({
        bufnr = buf,
        scope = 'cursor',
        focus = false,
      })
    end,
  },
})
