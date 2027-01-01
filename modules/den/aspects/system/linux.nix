{ lib, ... }:
let
  secretOf = name: "users/${name}/password_hash";
in
{
  system.linux = {
    nixos =
      { host, pkgs, ... }:
      {
        boot = {
          kernelModules = [ "tcp_bbr" ];
          kernel.sysctl = {
            "kernel.kptr_restrict" = 2;
            "kernel.dmesg_restrict" = 1;
            "kernel.unprivileged_bpf_disabled" = 1;
            "net.core.bpf_jit_harden" = 2;
            "net.core.default_qdisc" = "fq";
            "net.ipv4.tcp_congestion_control" = "bbr";
            "fs.protected_fifos" = 2;
            "fs.protected_regular" = 2;
          };
        };
        security = {
          protectKernelImage = true;
          nix-secrets.secrets = lib.mapAttrs' (
            name: _: lib.nameValuePair (secretOf name) { neededForUsers = true; }
          ) host.users;
          sudo-rs = {
            enable = true;
            execWheelOnly = true;
          };
          shadow.su.package = pkgs.shadow.su;
        };
        users.mutableUsers = false;
        services = {
          earlyoom.enable = true;
          journald.settings.Journal = {
            SystemMaxUse = "500M";
            RuntimeMaxUse = "64M";
            MaxRetentionSec = "1month";
          };
        };
        systemd = {
          enableEmergencyMode = false;
          oomd.enable = false;
          settings.Manager = {
            RuntimeWatchdogSec = "15s";
            RebootWatchdogSec = "30s";
            KExecWatchdogSec = "1m";
          };
        };
        programs.nix-ld.enable = true;
      };

    provides.to-users.user =
      { config, user, ... }:
      {
        hashedPasswordFile = config.security.nix-secrets.secrets.${secretOf user.name}.path;
      };
  };
}
