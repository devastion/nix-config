{ lib, ... }:
let
  inherit (lib) mkOption types;
  pathEntry = types.either types.str (
    types.submodule {
      options = {
        directory = mkOption { type = types.str; };
        mode = mkOption { type = types.str; };
      };
    }
  );
  paths = mkOption {
    type = types.listOf pathEntry;
    default = [ ];
  };
  pathGroups = types.submodule {
    options = {
      directories = paths;
      home = paths;
    };
  };
  strList = mkOption {
    type = types.listOf types.str;
    default = [ ];
  };
in
{
  den.attributes = {
    persist = {
      description = "Paths that survive a reboot and are backed up: system directories, and home-relative ones. `home` in an aspect that a user includes is for that user, and in one that a host includes for every account on it. Read by storage.impermanence.";
      type = pathGroups;
    };
    cache = {
      description = "Regenerable paths that survive a reboot on /cache without being backed up. Same scoping rules as persist. Read by storage.impermanence.";
      type = pathGroups;
    };
    backupExcludes = {
      description = "Paths or patterns excluded from Restic backups. System paths are prefixed with the impermanence store; home paths are scoped to the emitting user (or all users when emitted by a host).";
      type = types.submodule {
        options = {
          system = strList;
          home = strList;
        };
      };
    };
    openPorts = {
      description = "Port to open on the home network and Tailscale. Bare ports default to TCP. Read by network.firewall.";
      type = types.coercedTo types.port (port: { inherit port; }) (
        types.submodule {
          options = {
            port = mkOption { type = types.port; };
            protocol = mkOption {
              type = types.enum [
                "tcp"
                "udp"
              ];
              default = "tcp";
            };
          };
        }
      );
    };
    webApps = {
      description = "Local web app to serve at <name>.<domain>. Read by services.caddy and services.glance.";
      type = types.submodule {
        options = {
          name = mkOption { type = types.str; };
          fqdn = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Explicit FQDN for this web app when outside <name>.<host.domain>.";
          };
          port = mkOption { type = types.port; };
        };
      };
    };
    homebrewCasks = {
      description = "Homebrew casks to install on the Mac, by name or with their options. Read by macos.homebrew.";
      type = types.either types.str (types.attrsOf types.raw);
    };
    treesitterParsers = {
      description = "Tree-sitter parsers that Neovim loads. Read by dev.neovim.";
      type = types.str;
    };
    userSecrets = {
      description = "Names of secrets that the Mac's primary user can read. Read by security.nix-secrets.";
      type = types.str;
    };
    healthProbes = {
      description = "Additional healthcheck probes run by services.healthchecks.";
      type = types.submodule {
        options = {
          packages = mkOption {
            type = types.listOf types.package;
            default = [ ];
          };
          script = mkOption { type = types.lines; };
        };
      };
    };
  };
}
