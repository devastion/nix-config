local health = {}

function health.check()
  vim.health.start('file-operations.nvim')
  if vim.fn.has('nvim-0.13') == 1 then
    vim.health.ok('Neovim is 0.13 or newer')
  else
    vim.health.error('Neovim 0.13 or newer is required')
  end
  if require('file-operations.config').configured then
    vim.health.ok('setup() ran')
  else
    vim.health.warn(
      'setup() did not run, so everything counts as secret',
      'Call require("file-operations.config").setup() with is_secret'
    )
  end
  if vim.fn.executable('trash-put') == 1 then
    vim.health.ok('trash-put is installed')
  else
    vim.health.warn(
      'trash-put is missing, so :TrashFile fails',
      'Install trash-cli'
    )
  end
  local reveal = vim.fn.has('mac') == 1 and 'open' or 'dbus-send'
  if vim.fn.executable(reveal) == 1 then
    vim.health.ok(reveal .. ' is installed')
  else
    vim.health.warn(
      reveal .. ' is missing, so :ShowInSystemExplorer only opens the folder'
    )
  end
end

return health
