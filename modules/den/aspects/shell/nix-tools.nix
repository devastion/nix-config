{
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs.nix-index-database.url = "github:nix-community/nix-index-database";

  shell.nix-tools = {
    settings.smallDatabase = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Use the smaller /bin-only nix-index database.";
    };

    homeManager =
      {
        config,
        host,
        inputs',
        pkgs,
        zshHelpers,
        ...
      }:
      let
        inherit (zshHelpers) completion init;
        nixDiff = lib.getExe pkgs.nix-diff;
        nixTree = lib.getExe pkgs.nix-tree;
      in
      {
        imports = [ inputs.nix-index-database.homeModules.nix-index ];

        home = {
          packages = [
            pkgs.nix-diff
            pkgs.nix-tree
            (completion "nix-diff" "${nixDiff} --zsh-completion-script ${nixDiff}")
            (completion "nix-tree" "${nixTree} --zsh-completion-script ${nixTree}")
            (pkgs.writeShellApplication {
              name = "ns";
              runtimeInputs = [
                pkgs.fzf
                pkgs.nix-search-tv
              ];
              text = ''exec bash ${pkgs.nix-search-tv.src}/nixpkgs.sh "$@"'';
            })
          ];
          shellAliases.drv-diff = "nix-diff --context 3";
        };

        programs = {
          nix-index = lib.mkIf host.settings.shell.nix-tools.smallDatabase {
            package = inputs'.nix-index-database.packages.nix-index-with-small-db;
            symlinkToCacheHome = false;
          };
          nix-index-database.comma.enable = true;
          nix-search-tv.enable = true;
          nix-your-shell = {
            enable = true;
            enableZshIntegration = false;
          };
          zsh.initContent = init "nix-your-shell" "${lib.getExe config.programs.nix-your-shell.package} zsh";
        };
      };
  };
}
