local lazy = require('devastion.utils.lazy')
local task = require('devastion.utils.task')
local toolchain = require('devastion.utils.toolchain')
local util = require('devastion.utils')

local filetypes =
  { 'javascript', 'javascriptreact', 'typescript', 'typescriptreact' }

---@type table<string, fun(dap: table)>
local debuggers = {}

debuggers['debugpy-adapter'] = function(dap)
  dap.adapters.python = { type = 'executable', command = 'debugpy-adapter' }
  dap.configurations.python = {
    {
      type = 'python',
      request = 'launch',
      name = 'Run Python file',
      program = '${file}',
      python = function()
        return { toolchain.python(vim.api.nvim_buf_get_name(0)) }
      end,
    },
  }
end

function debuggers.dlv(dap)
  local dap_go = require('dap-go')
  local setup = dap_go.setup
  function dap_go.setup(options)
    dap.configurations.go = {}
    setup(options)
  end
  dap_go.setup()
end

debuggers['js-debug'] = function(dap)
  dap.adapters['pwa-node'] = {
    type = 'server',
    host = '127.0.0.1',
    port = '${port}',
    executable = { command = 'js-debug', args = { '${port}', '127.0.0.1' } },
  }
  dap.listeners.before.event_initialized.node_output = function(session)
    if session.parent or session.config.type ~= 'pwa-node' then return end
    function session:event_terminated()
      if not self.closed then self:disconnect({ terminateDebuggee = false }) end
    end
  end
  for _, filetype in ipairs(filetypes) do
    dap.configurations[filetype] = {
      {
        type = 'pwa-node',
        request = 'launch',
        name = 'Run with Node',
        program = '${file}',
        cwd = '${workspaceFolder}',
      },
      {
        type = 'pwa-node',
        request = 'attach',
        name = 'Attach to Node inspector',
        port = 9229,
        cwd = '${workspaceFolder}',
      },
      {
        type = 'pwa-node',
        request = 'attach',
        name = 'Attach to process',
        processId = require('dap.utils').pick_process,
      },
    }
  end
end

debuggers['lldb-dap'] = function(dap)
  dap.adapters.lldb = { type = 'executable', command = 'lldb-dap' }
  dap.configurations.rust = {
    {
      type = 'lldb',
      request = 'launch',
      name = 'Debug Rust binary',
      cwd = '${workspaceFolder}',
      program = function()
        local root = vim.fs.root(0, 'Cargo.toml') or vim.fn.getcwd()
        return vim.fn.input('Binary: ', root .. '/target/debug/', 'file')
      end,
    },
  }
end

local load = lazy.load(
  { 'nvim-dap', 'nvim-dap-view', 'nvim-dap-go' },
  function()
    local dap = require('dap')
    require('dap-view').setup({
      auto_toggle = true,
      virtual_text = { enabled = true },
    })
    for executable, setup in pairs(debuggers) do
      if vim.fn.executable(executable) == 1 then setup(dap) end
    end
  end
)
lazy.on('nvim-dap', 'CmdUndefined', load, 'Dap*')

for key, item in pairs({
  c = { 'continue', 'Start or continue' },
  C = { 'run_to_cursor', 'Run to cursor' },
  l = { 'run_last', 'Run last' },
  p = { 'pause', 'Pause' },
  x = { 'terminate', 'Terminate', { hierarchy = true } },
  b = { 'toggle_breakpoint', 'Toggle breakpoint' },
  i = { 'step_into', 'Step into' },
  o = { 'step_over', 'Step over' },
  O = { 'step_out', 'Step out' },
}) do
  util.map('n', '<leader>d' .. key, function()
    load()
    require('dap')[item[1]](item[3])
  end, item[2])
end
util.map('n', '<leader>dR', function()
  load()
  local dap = require('dap')
  local session = dap.session()
  if not (session and session.parent) then
    dap.restart()
    return
  end
  if task.is_running('debug') then return end
  task.start('debug', function()
    dap.terminate({ hierarchy = true })
    for _ = 1, 100 do
      if vim.tbl_isempty(dap.sessions()) then break end
      vim.async.sleep(50)
    end
    vim.schedule(dap.run_last)
  end)
end, 'Restart')
util.map('n', '<leader>dB', function()
  vim.ui.input({ prompt = 'Breakpoint condition: ' }, function(condition)
    if not condition or condition == '' then return end
    load()
    require('dap').set_breakpoint(condition)
  end)
end, 'Conditional breakpoint')
util.map('n', '<leader>dr', function()
  load()
  require('dap').repl.toggle()
end, 'Toggle REPL')
util.map('n', '<leader>du', function()
  load()
  require('dap-view').toggle()
end, 'Toggle debug view')
util.map({ 'n', 'x' }, '<leader>de', function()
  load()
  require('dap-view').hover()
end, 'Evaluate expression')

return load
