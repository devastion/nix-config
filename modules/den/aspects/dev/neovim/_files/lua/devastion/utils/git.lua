local task = require('devastion.utils.task')
local util = require('devastion.utils')

local git = {}

---@return string?
function git.find_root()
  local root = vim.fs.root(0, '.git') or vim.fs.root(vim.fn.getcwd(), '.git')
  if not root then util.warn('No Git repository found') end
  return root
end

---@param arguments string[]
---@param message string shown when the command succeeds
function git.run(arguments, message)
  local root = git.find_root()
  if not root then return end
  task.start('git', function()
    local command = vim.list_extend({ 'git', '-C', root }, arguments)
    local result = task.system(command, { text = true })
    if result.code == 0 then
      vim.notify(message)
    else
      util.warn('Git: ' .. vim.trim(result.stderr))
    end
  end)
end

return git
