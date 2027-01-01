local flake = '(builtins.getFlake "git+file://${toString ./.}")'
local macbook = flake .. '.darwinConfigurations.macbook.options'
local options = {
  darwin = { expr = macbook },
  nixos = { expr = flake .. '.nixosConfigurations.ideapad.options' },
  home_manager = {
    expr = macbook .. '.home-manager.users.type.getSubOptions []',
  },
}

---@type vim.lsp.Config
return {
  filetypes = { 'nix' },
  root_markers = { 'flake.nix', '.git' },
  cmd = function(dispatchers, config)
    return vim.lsp.rpc.start({ 'nixd' }, dispatchers, { cwd = config.root_dir })
  end,
  settings = { nixd = {} },
  before_init = function(_, config)
    local root = config.root_dir
    if
      root
      and vim.uv.fs_stat(root .. '/flake.nix')
      and vim.uv.fs_stat(root .. '/modules/den')
    then
      config.settings.nixd.options = options
    end
  end,
}
