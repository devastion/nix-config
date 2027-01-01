{
  den,
  desktop,
  inputs,
  lib,
  network,
  security,
  system,
  ...
}:
let
  inherit (den.lib.policy) pipe;
  provenancePipe =
    attribute:
    {
      user ? null,
      ...
    }:
    lib.optional (user == null) (pipe.from attribute [ pipe.withProvenance ]);
in
{
  imports = [
    inputs.den.flakeModules.dendritic
    inputs.den.flakeModules.strict
  ]
  ++ map (name: inputs.den.namespace name false) (builtins.attrNames (builtins.readDir ./aspects));

  flake-file.inputs = {
    den.url = "github:denful/den";
    darwin.url = "github:nix-darwin/nix-darwin";
    home-manager.url = "github:nix-community/home-manager";
  };

  den = {
    migrations.user-host-content.acknowledged = true;

    reservedKeys = [ "settings" ];

    policies = lib.mapAttrs (_: provenancePipe) {
      backup-exclude-sources = "backupExcludes";
      cache-sources = "cache";
      persist-sources = "persist";
    };

    default = {
      includes = [
        den.batteries.self'
        den.batteries.inputs'
      ];
    };

    schema.host = {
      policyEnforcement = "strict";
      admits = {
        default = "deny";
        allow = [
          den.batteries.mutual-provider
          den.batteries.unfree
          den.batteries.user-attributes
        ];
      };
      includes = [
        den.batteries.hostname
        den.batteries.mutual-provider
        (den.batteries.user-attributes {
          attributes = [
            "persist"
            "cache"
            "backupExcludes"
          ];
        })
        desktop.stylix
        network.tailscale
        security.nix-secrets
        system.locale
        system.nix
        {
          os =
            { host, pkgs, ... }:
            {
              system.stateVersion = host.stateVersion;
              environment.systemPackages = map lib.hiPrio [
                pkgs.uutils-coreutils-noprefix
                pkgs.uutils-diffutils
                pkgs.uutils-findutils
                pkgs.uutils-sed
              ];
              home-manager = {
                backupFileExtension = lib.mkDefault "hm-backup";
                useGlobalPkgs = true;
                useUserPackages = true;
              };
            };
        }
      ];
    };

    schema.user = {
      config.classes = lib.mkDefault [
        "user"
        "homeManager"
      ];
      includes = [
        den.batteries.define-user
        {
          homeManager =
            { host, user, ... }:
            {
              home.stateVersion = lib.throwIf (
                user.homeStateVersion == null
              ) "Set users.${user.name}.homeStateVersion on host ${host.name}." user.homeStateVersion;
            };
        }
      ];
    };
  };
}
