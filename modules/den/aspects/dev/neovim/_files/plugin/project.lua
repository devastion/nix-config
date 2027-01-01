local project = require('devastion.utils.project')
local session = require('devastion.utils.session')
local task = require('devastion.utils.task')
local util = require('devastion.utils')

vim.api.nvim_create_autocmd('VimLeavePre', {
  group = util.group('project'),
  desc = 'Stop the project check',
  callback = project.stop,
})

---@param picker string
---@return fun()
local function open(picker)
  return function()
    local root = project.find_root()
    if not root then return end
    require('devastion.plugins.fzf').pick(picker, { cwd = root })
  end
end

util.map('n', '<leader>fP', open('files'), 'Files (project root)')
util.map('n', '<leader>sP', open('live_grep'), 'Grep (project root)')
util.map('n', '<leader>Fp', function()
  local root = project.find_root()
  if not root then return end
  vim.api.nvim_set_current_dir(root)
  vim.notify('Working directory: ' .. vim.fn.fnamemodify(root, ':~'))
end, 'Use the project root as working directory')

util.map('n', '<leader>Pp', function()
  local roots, seen = {}, {} ---@type string[], table<string, true>
  for _, file in ipairs(vim.list_slice(vim.v.oldfiles, 1, 300)) do
    local root = vim.fs.root(file, '.git')
    if root and not seen[root] then
      seen[root] = true
      roots[#roots + 1] = root
    end
  end
  vim.ui.select(roots, {
    prompt = 'Projects',
    format_item = function(root)
      return vim.fn.fnamemodify(root, ':~')
    end,
  }, function(root)
    if root then
      session.switch(root, function()
        require('devastion.plugins.fzf').pick('files')
      end)
    end
  end)
end, 'Recent projects')

---@async
---@param root string
local function check(root)
  local found = project.checks(root)
  if #found == 0 then
    util.warn('No check for ' .. root)
    return
  end
  if #found == 1 then return project.run(found[1], root) end
  vim.ui.select(found, {
    prompt = 'Check project',
    format_item = function(command)
      return table.concat(command, ' ')
    end,
  }, function(command)
    if command then project.run(command, root) end
  end)
end

util.map('n', '<leader>Pc', function()
  local root = project.find_root()
  if not root then return end
  task.start('check', function()
    check(root)
  end)
end, 'Check project')
util.map('n', '<leader>Ps', function()
  local stopped = task.stop('check')
  stopped = project.stop() or stopped
  vim.notify(stopped and 'Check stopped' or 'No check is running')
end, 'Stop project check')
