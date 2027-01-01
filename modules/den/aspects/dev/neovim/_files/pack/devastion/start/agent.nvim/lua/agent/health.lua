local health = {}

function health.check()
  local config = require('agent.config')
  vim.health.start('agent.nvim')
  if vim.fn.has('nvim-0.13') == 1 then
    vim.health.ok('Neovim is 0.13 or newer')
  else
    vim.health.error('Neovim 0.13 or newer is required')
  end
  if config.configured then
    vim.health.ok('setup() ran')
  else
    vim.health.warn(
      'setup() did not run, so everything counts as secret',
      'Call require("agent.config").setup() with is_secret'
    )
  end
  local installed = require('agent.tools').installed()
  if #installed > 0 then
    vim.health.ok('Agents: ' .. table.concat(installed, ', '))
  else
    vim.health.error(
      'No agent is installed',
      'Install claude, codex, pi or agy'
    )
  end
  if vim.fn.executable('git') == 1 then
    vim.health.ok('git is installed')
  else
    vim.health.warn('git is missing, so :Agent files cannot list files')
  end
end

return health
