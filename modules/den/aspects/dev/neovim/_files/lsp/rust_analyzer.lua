-- Based on nvim-lspconfig (Apache-2.0).

local workspaces = {} ---@type table<string, string>
local sysroots = {} ---@type table<string, string|false>

---@return string?
local function standard_library()
  local cwd = vim.fn.getcwd()
  if sysroots[cwd] == nil then
    local command = { 'rustc', '--print', 'sysroot' }
    local ok, result = pcall(function()
      return vim.system(command, { text = true }):wait()
    end)
    sysroots[cwd] = ok and result.code == 0 and vim.trim(result.stdout)
  end
  local sysroot = sysroots[cwd]
  return sysroot and sysroot .. '/lib/rustlib/src/rust/library' or nil
end

---@param path string
---@return boolean
local function is_library(path)
  local cargo = vim.env.CARGO_HOME or vim.fs.normalize('~/.cargo')
  local rustup = vim.env.RUSTUP_HOME or vim.fs.normalize('~/.rustup')
  local folders = {
    rustup .. '/toolchains',
    cargo .. '/registry/src',
    cargo .. '/git/checkouts',
  }
  folders[#folders + 1] = standard_library()
  return vim.iter(folders):any(function(folder)
    return vim.fs.relpath(folder, path) ~= nil
  end)
end

---@param crate string
---@param on_dir fun(root?: string)
local function find_workspace(crate, on_dir)
  if workspaces[crate] then return on_dir(workspaces[crate]) end
  local command = { 'cargo', 'metadata', '--no-deps', '--format-version', '1' }
  vim.list_extend(command, { '--manifest-path', crate .. '/Cargo.toml' })
  vim.system(command, { text = true }, function(result)
    if result.code ~= 0 then
      vim.schedule(function()
        local message = 'rust_analyzer: "cargo metadata" failed: '
        vim.notify(message .. result.stderr, vim.log.levels.WARN)
      end)
      return
    end
    local root = vim.json.decode(result.stdout).workspace_root
    workspaces[crate] = root and vim.fs.normalize(root) or crate
    on_dir(workspaces[crate])
  end)
end

---@param command lsp.Command
local function run_single(command)
  local args = command.arguments[1].args
  local cargo = vim.list_extend({ 'cargo' }, args.cargoArgs)
  if args.executableArgs and #args.executableArgs > 0 then
    cargo[#cargo + 1] = '--'
    vim.list_extend(cargo, args.executableArgs)
  end
  local options = { cwd = args.cwd, env = args.environment }
  local result = vim.system(cargo, options):wait()
  local ok = result.code == 0
  vim.notify(
    ok and result.stdout or result.stderr,
    ok and vim.log.levels.INFO or vim.log.levels.ERROR
  )
end

---@type vim.lsp.Config
return {
  cmd = { 'rust-analyzer' },
  filetypes = { 'rust' },
  root_dir = function(buf, on_dir)
    if vim.fn.executable('cargo') == 0 then
      vim.notify_once('rust_analyzer: cargo not found', vim.log.levels.WARN)
      return
    end
    local path = vim.api.nvim_buf_get_name(buf)
    local clients = vim.lsp.get_clients({ name = 'rust_analyzer' })
    if #clients > 0 and is_library(path) then
      return on_dir(clients[#clients].config.root_dir)
    end
    local crate = vim.fs.root(path, 'Cargo.toml')
    if crate then return find_workspace(crate, on_dir) end
    on_dir(vim.fs.root(path, { 'rust-project.json', '.git' }))
  end,
  capabilities = {
    experimental = {
      serverStatusNotification = true,
      commands = {
        commands = {
          'rust-analyzer.showReferences',
          'rust-analyzer.runSingle',
          'rust-analyzer.debugSingle',
        },
      },
    },
  },
  settings = {
    ['rust-analyzer'] = {
      check = { command = 'clippy' },
      lens = {
        enable = true,
        debug = { enable = true },
        implementations = { enable = true },
        references = {
          adt = { enable = true },
          enumVariant = { enable = true },
          method = { enable = true },
          trait = { enable = true },
        },
        run = { enable = true },
        updateTest = { enable = true },
      },
    },
  },
  before_init = function(params, config)
    params.initializationOptions = config.settings['rust-analyzer']
    vim.lsp.commands['rust-analyzer.runSingle'] = run_single
  end,
  on_init = function(client)
    vim.lsp.on_type_formatting.enable(true, { client_id = client.id })
  end,
}
