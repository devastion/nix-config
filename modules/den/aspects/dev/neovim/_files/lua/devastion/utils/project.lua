local task = require('devastion.utils.task')
local toolchain = require('devastion.utils.toolchain')
local util = require('devastion.utils')

local project = {}

local markers = {
  '.git',
  'flake.nix',
  'Cargo.toml',
  'go.mod',
  'pyproject.toml',
  'package.json',
  '.luarc.json',
}
local checks = {
  { 'Cargo.toml', { 'cargo', 'check' } },
  { 'go.mod', { 'go', 'test', './...' } },
  {
    'flake.nix',
    { 'nix', 'flake', 'check', '--no-build', '--no-write-lock-file' },
  },
  { 'pyproject.toml', { 'python3', '-m', 'pytest' } },
  { '.luarc.json', { 'stylua', '--check', '.' } },
}
local package_managers = {
  ['bun.lock'] = 'bun',
  ['bun.lockb'] = 'bun',
  ['package-lock.json'] = 'npm',
  ['pnpm-lock.yaml'] = 'pnpm',
  ['yarn.lock'] = 'yarn',
}
local errorformat = table.concat({
  '%DIn %f',
  '%*[ ]--> %f:%l:%c',
  '%*[ ]at %f:%l:%c:',
  '%.%#(in test file %f\\, line %l)',
  '%f:%l:%c: %m',
  '%f:%l: %m',
  '%*[ ]%f:%l:%c: %m',
  '%*[ ]%f:%l: %m',
}, ',')

local job ---@type vim.SystemObj?

---@param from integer|string buffer or path
---@return string?
function project.root(from)
  return vim.fs.root(from, { markers })
end

---@return string?
function project.find_root()
  local root = project.root(0) or project.root(vim.fn.getcwd())
  if not root then util.warn('No project found') end
  return root
end

---@async
---@param root string
---@return boolean
local function has_just_check(root)
  if vim.fn.executable('just') == 0 then return false end
  local command = { 'just', '--summary' }
  local result = task.system(command, { cwd = root, text = true })
  return result.code == 0
    and vim.list_contains(vim.split(vim.trim(result.stdout), ' '), 'check')
end

---@param root string
---@return string[]?
local function package_test(root)
  local path = root .. '/package.json'
  if not vim.uv.fs_stat(path) then return end
  local ok, package = pcall(vim.json.decode, vim.fn.readblob(path))
  if not ok or not vim.tbl_get(package, 'scripts', 'test') then return end
  local repository = vim.fs.root(root, '.git')
  local lockfile = vim.fs.find(vim.tbl_keys(package_managers), {
    path = root,
    upward = true,
    stop = vim.fs.dirname(repository or root),
  })[1]
  local manager = package_managers[vim.fs.basename(lockfile or '')] or 'pnpm'
  return { manager, 'run', 'test' }
end

---@async
---@param root string
---@return string[][]
function project.checks(root)
  local found = {} ---@type string[][]
  if has_just_check(root) then found[1] = { 'just', 'check' } end
  for _, check in ipairs(checks) do
    if vim.uv.fs_stat(root .. '/' .. check[1]) then
      local command = vim.deepcopy(check[2])
      if command[1] == 'python3' then command[1] = toolchain.python(root) end
      found[#found + 1] = command
    end
  end
  found[#found + 1] = package_test(root)
  return found
end

---@return boolean
function project.stop()
  if not job then return false end
  if not vim.uv.kill(-job.pid, 'sigterm') then job:kill('sigterm') end
  job = nil
  return true
end

---@param command string[]
---@param folder string
function project.run(command, folder)
  project.stop()
  local title = table.concat(command, ' ')
  vim.notify('Running ' .. title)
  local current ---@type vim.SystemObj
  current = vim.system(
    command,
    { cwd = folder, text = true, detach = true },
    vim.schedule_wrap(function(result)
      if job ~= current then return end
      job = nil
      local output = ('In %s\n%s%s'):format(
        folder,
        result.stdout,
        result.stderr
      )
      vim.fn.setqflist({}, ' ', {
        title = title,
        lines = vim.split(output:gsub('\27%[[%d;]*m', ''), '\n'),
        efm = errorformat,
      })
      if result.code == 0 then
        vim.notify(title .. ' passed')
        return
      end
      util.warn(('%s failed (exit code %d)'):format(title, result.code))
      vim.cmd('botright copen')
    end)
  )
  job = current
end

---@return boolean
function project.check_file()
  local path = vim.api.nvim_buf_get_name(0)
  local name = vim.fs.basename(path)
  local command = name:find('%.bats$') and 'bats'
    or (name:find('^tests?%.nix$') or name:find('%.test%.nix$'))
      and 'nix-unit'
  if not command then return false end
  project.run({ command, path }, vim.fs.dirname(path))
  return true
end

return project
