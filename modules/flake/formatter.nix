{ styluaSettings, ... }:
let
  zsh = "modules/den/aspects/shell/zsh/_files";
in
{
  perSystem =
    { lib, pkgs, ... }:
    {
      formatter = pkgs.treefmt.withConfig {
        settings = {
          tree-root-file = "flake.nix";
          formatter = {
            nixfmt = {
              command = lib.getExe pkgs.nixfmt;
              includes = [ "*.nix" ];
              priority = 1;
            };
            deadnix = {
              command = lib.getExe pkgs.deadnix;
              options = [ "--edit" ];
              includes = [ "*.nix" ];
            };
            statix = {
              command = toString (
                pkgs.writeShellScript "statix-fix" ''
                  for file in "$@"; do
                    ${lib.getExe pkgs.statix} fix "$file"
                  done
                ''
              );
              includes = [ "*.nix" ];
            };
            shellcheck = {
              command = lib.getExe pkgs.shellcheck;
              includes = [ "*.sh" ];
            };
            stylua = {
              command = lib.getExe pkgs.stylua;
              options = [
                "--config-path"
                (toString ((pkgs.formats.toml { }).generate "stylua.toml" styluaSettings))
              ];
              includes = [ "*.lua" ];
            };
            taplo = {
              command = lib.getExe pkgs.taplo;
              options = [ "format" ];
              includes = [ "*.toml" ];
            };
            shfmt = {
              command = lib.getExe pkgs.shfmt;
              options = [
                "-w"
                "-ci"
                "-sr"
                "-i"
                "2"
              ];
              includes = [ "*.sh" ];
            };
            shfmt-zsh = {
              command = lib.getExe pkgs.shfmt;
              options = [
                "-w"
                "-ln"
                "zsh"
                "-i"
                "2"
              ];
              includes = [
                "*.zsh"
                "${zsh}/z*"
                "${zsh}/functions/*"
                "${zsh}/completion/_*"
              ];
            };
            mdformat = {
              command = lib.getExe (
                pkgs.mdformat.withPlugins (plugins: [
                  plugins.mdformat-frontmatter
                  plugins.mdformat-gfm
                ])
              );
              options = [ "--number" ];
              includes = [ "*.md" ];
            };
            oxfmt = {
              command = lib.getExe pkgs.oxfmt;
              options = [
                "--config"
                (toString (pkgs.writers.writeJSON "oxfmtrc.json" { printWidth = 80; }))
              ];
              includes = [ "*.json" ];
              excludes = [ "modules/den/hosts/*/facter.json" ];
            };
          };
        };
      };
    };
}
