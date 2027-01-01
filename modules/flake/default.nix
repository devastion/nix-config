{
  den,
  inputs,
  lib,
  self,
  ...
}:
{
  imports = [
    inputs.flake-file.flakeModules.dendritic
    inputs.flake-file.flakeModules.auto-follow
  ];

  flake-file = {
    description = "My infrastructure and dotfiles using nix configuration.";
    inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      checks = {
        formatting = config.formatter.check self;
      }
      // lib.mapAttrs (
        _: host: (lib.getAttrFromPath host.intoAttr self).config.system.build.toplevel
      ) den.hosts.${system};

      devShells.default = pkgs.mkShell {
        packages = [
          pkgs.age
          pkgs.age-plugin-se
          pkgs.nixos-anywhere
          pkgs.nvd
          pkgs.ssh-to-age
        ];
      };

      packages = lib.filterAttrs (_: lib.isDerivation) (
        lib.makeScope pkgs.newScope (
          final:
          lib.packagesFromDirectoryRecursive {
            inherit (final) callPackage;
            directory = ../../packages;
          }
        )
      );
    };
}
