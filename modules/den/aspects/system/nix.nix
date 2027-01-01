{
  lib,
  self,
  ...
}:
{
  system.nix = {
    settings = {
      maxJobs = lib.mkOption {
        type = lib.types.either lib.types.str lib.types.ints.positive;
        default = "auto";
        description = "Maximum concurrent Nix build jobs.";
      };
      cores = lib.mkOption {
        type = lib.types.ints.unsigned;
        default = 0;
        description = "Number of CPU cores per Nix build job (0 means all).";
      };
      daemonMemoryHigh = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Optional systemd MemoryHigh limit for nix-daemon on NixOS.";
      };
    };

    os =
      {
        host,
        ...
      }:
      let
        cfg = host.settings.system.nix;
      in
      {
        nix = {
          channel.enable = false;
          settings = {
            experimental-features = [
              "nix-command"
              "flakes"
            ];
            use-xdg-base-directories = true;
            warn-dirty = false;
            fallback = true;
            connect-timeout = 5;
            http-connections = 50;
            download-buffer-size = 268435456;
            stalled-download-timeout = 60;
            narinfo-cache-negative-ttl = 600;
            max-jobs = cfg.maxJobs;
            inherit (cfg) cores;
            min-free = 1073741824;
            max-free = 5368709120;
            keep-outputs = true;
            substituters = [ "https://nix-community.cachix.org" ];
            trusted-public-keys = [
              "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
            ];
          };
          optimise.automatic = true;
        };
        programs.nh = {
          enable = true;
          flake = host.checkout;
          clean = {
            enable = true;
            extraArgs = "--keep 5 --keep-since 14d";
          };
        };
      };

    provides.to-users.homeManager =
      { config, ... }:
      {
        nix.extraOptions = ''
          !include ${config.xdg.configHome}/nix/access-tokens.conf
        '';
      };

    darwin = {
      nix.settings.sandbox = "relaxed";
      system.configurationRevision = self.rev or self.dirtyRev or null;
    };

    nixos =
      { host, ... }:
      let
        inherit (host.settings.system.nix) daemonMemoryHigh;
      in
      {
        nix = {
          daemonCPUSchedPolicy = "idle";
          daemonIOSchedClass = "idle";
        };
        systemd.services.nix-daemon.serviceConfig.MemoryHigh = lib.mkIf (
          daemonMemoryHigh != null
        ) daemonMemoryHigh;
      };
  };
}
