local lazy = require('devastion.utils.lazy')
local toolchain = require('devastion.utils.toolchain')
local util = require('devastion.utils')

---@param path string
---@return string?
local function test_runner(path)
  local deno = vim.fs.root(path, { { 'deno.json', 'deno.jsonc', 'deno.lock' } })
  local repository = vim.fs.root(path, '.git')
  local folder = vim.fs.root(path, 'package.json')
  if deno and (not folder or #deno >= #folder) then return end
  while folder do
    local file = io.open(folder .. '/package.json')
    local ok, package = pcall(vim.json.decode, file and file:read('*a') or '')
    if file then file:close() end
    if ok and type(package) == 'table' then
      local used = vim.tbl_extend(
        'force',
        package.dependencies or {},
        package.devDependencies or {}
      )
      if used.vitest then return 'vitest' end
      if used.jest then return 'jest' end
    end
    if folder == repository then return end
    folder = vim.fs.root(vim.fs.dirname(folder), 'package.json')
  end
end

---@param path string
---@return string?
local function busted_root(path)
  return vim.fs.root(path, '.busted')
end

---@type table<string, fun(): table[]>
local adapters = {}

function adapters.bash()
  local adapter = require('neotest-bash')
  local subprocess = require('neotest.lib').subprocess
  local discover_positions = adapter.discover_positions
  function adapter.discover_positions(path)
    if subprocess.enabled() then
      subprocess.request(
        'nvim_exec_lua',
        "vim.treesitter.language.register('bash', 'sh')",
        {}
      )
    end
    return discover_positions(path)
  end
  local build_spec = adapter.build_spec
  function adapter.build_spec(arguments)
    if arguments.tree:data().type == 'test' then
      return build_spec(arguments)
    end
  end
  return { adapter }
end

function adapters.go()
  return { require('neotest-golang') }
end

function adapters.lua()
  local adapter =
    require('neotest-busted')({ busted_command = 'busted', no_nvim = true })
  local compat = require('neotest-busted.compat')
  if
    util.expect(
      'neotest-busted compat.tbl_islist',
      compat.tbl_islist,
      'function'
    )
  then
    compat.tbl_islist = function(value)
      return vim.islist(value)
    end
  end
  local is_test_file = adapter.is_test_file
  adapter.root = busted_root
  function adapter.is_test_file(path)
    return is_test_file(path) and busted_root(path) ~= nil
  end
  return { adapter }
end

function adapters.python()
  return {
    require('neotest-python')({ runner = 'pytest', python = toolchain.python }),
  }
end

function adapters.typescript()
  local found = {}
  for _, name in ipairs({ 'vitest', 'jest' }) do
    local adapter = require('neotest-' .. name)
    local root = adapter.root
    function adapter.root(folder)
      return test_runner(folder) == name and root(folder) or nil
    end
    function adapter.is_test_file(path)
      return path ~= nil
        and (path:find('%.test%.[cm]?[jt]sx?$') ~= nil or path:find(
          '%.spec%.[cm]?[jt]sx?$'
        ) ~= nil or path:find('/__tests__/.+%.[cm]?[jt]sx?$') ~= nil)
        and test_runner(path) == name
    end
    found[#found + 1] = adapter
  end
  return found
end

local load = lazy.load({
  'nvim-nio',
  'plenary.nvim',
  'neotest',
  'neotest-bash',
  'neotest-busted',
  'neotest-golang',
  'neotest-jest',
  'neotest-python',
  'neotest-vitest',
}, function()
  local found = {} ---@type table[]
  for parser, create in pairs(adapters) do
    if vim.treesitter.language.add(parser) then
      vim.list_extend(found, create())
    end
  end
  require('neotest').setup({ adapters = found })
end)
lazy.on('neotest', 'CmdUndefined', load, 'Neotest')

---@param key string
---@param desc string
---@param action fun(neotest: table)
local function map(key, desc, action)
  util.map('n', '<leader>t' .. key, function()
    load()
    action(require('neotest'))
  end, desc)
end

map('n', 'Run nearest test', function(neotest)
  neotest.run.run()
end)
map('T', 'Run all tests (cwd)', function(neotest)
  neotest.run.run(vim.fn.getcwd())
end)
map('l', 'Run last test', function(neotest)
  neotest.run.run_last()
end)
map('S', 'Stop test run', function(neotest)
  neotest.run.stop()
end)
map('w', 'Toggle watching file tests', function(neotest)
  neotest.watch.toggle(vim.api.nvim_buf_get_name(0))
end)
map('s', 'Toggle test summary', function(neotest)
  neotest.summary.toggle()
end)
map('o', 'Show test output', function(neotest)
  neotest.output.open({ enter = true })
end)
map('O', 'Toggle test output panel', function(neotest)
  neotest.output_panel.toggle()
end)
map('d', 'Debug nearest test', function(neotest)
  if vim.bo.filetype == 'lua' then
    util.warn('Lua tests have no debugger')
    return
  end
  require('devastion.plugins.dap')()
  neotest.run.run({ strategy = 'dap' })
end)
util.map('n', '<leader>tf', function()
  if require('devastion.utils.project').check_file() then return end
  load()
  require('neotest').run.run(vim.api.nvim_buf_get_name(0))
end, 'Run file tests')
