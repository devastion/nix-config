{ lib, ... }:
let
  hostKey = "/etc/ssh/remote_unlock_host_key";
  hostPublicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN5+RA8hBcfRFLHv2aKJp+aqbPntSTiVT1lrrJF4NqZX";
  interface = "wlo1";
  port = 22022;
  sshConfig = "remote-unlock-ssh.conf";
  wifiConfig = "/etc/wpa_supplicant/${interface}.conf";
in
{
  boot.remote-unlock = {
    userSecrets = "remote_unlock/address";

    nixos =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        device = "sys-subsystem-net-devices-${interface}.device";
        wpaSupplicant = lib.getExe' pkgs.wpa_supplicant "wpa_supplicant";
      in
      {
        security.nix-secrets = {
          secrets."remote_unlock/host_key" = { };
          templates."remote-unlock-wifi.conf".content = ''
            network={
              ssid="${config.security.nix-secrets.secrets."wifi/ssid".templateKey}"
              psk="${config.security.nix-secrets.secrets."wifi/password".templateKey}"
              key_mgmt=WPA-PSK WPA-PSK-SHA256
              ieee80211w=1
            }
          '';
        };

        boot.initrd = {
          availableKernelModules = [
            "ccm"
            "cmac"
            "ctr"
            "iwlmvm"
            "iwlwifi"
          ];
          extraFirmwarePaths = [ "iwlwifi-cc-a0-77.ucode" ];

          secrets = {
            ${hostKey} = config.security.nix-secrets.secrets."remote_unlock/host_key".path;
            ${wifiConfig} = config.security.nix-secrets.templates."remote-unlock-wifi.conf".path;
          };

          services.resolved.enable = false;

          network = {
            enable = true;
            flushBeforeStage2 = true;
            ssh = {
              enable = true;
              inherit port;
              authorizedKeys = lib.concatMap (user: lib.attrValues user.sshKeys) (lib.attrValues host.users);
              ignoreEmptyHostKeys = true;
              extraConfig = ''
                HostKey ${hostKey}
                AuthenticationMethods publickey
                DisableForwarding yes
                ForceCommand /bin/systemd-tty-ask-password-agent --watch
              '';
            };
          };

          systemd = {
            network.networks."10-${interface}" = {
              matchConfig.Name = interface;
              networkConfig.DHCP = "ipv4";
              dhcpV4Config.ClientIdentifier = "mac";
            };

            storePaths = [ wpaSupplicant ];

            services.remote-unlock-wifi = {
              description = "Wi-Fi for unlocking the disk remotely";
              wantedBy = [ "initrd.target" ];
              wants = [ device ];
              after = [
                device
                "initrd-nixos-copy-secrets.service"
              ];
              before = [
                "initrd-switch-root.target"
                "shutdown.target"
              ];
              conflicts = [
                "initrd-switch-root.target"
                "shutdown.target"
              ];
              unitConfig.DefaultDependencies = false;
              serviceConfig = {
                ExecStart = "${wpaSupplicant} -i ${interface} -c ${wifiConfig}";
                Restart = "on-failure";
                RestartSec = 2;
                TimeoutStopSec = 5;
              };
            };
          };
        };
      };

    darwin =
      { config, pkgs, ... }:
      {
        security.nix-secrets.templates.${sshConfig} = {
          owner = config.system.primaryUser;
          content = pkgs.writeText sshConfig ''
            Host ideapad-unlock
              HostName ${config.security.nix-secrets.secrets."remote_unlock/address".templateKey}
              Port ${toString port}
              User root
              HostKeyAlias ideapad-unlock
              UserKnownHostsFile ${pkgs.writeText "ideapad-unlock-known-hosts" "ideapad-unlock ${hostPublicKey}\n"}
              StrictHostKeyChecking yes
              ControlMaster no
              ControlPath none
              RequestTTY force
              ServerAliveInterval 5
              ServerAliveCountMax 3
          '';
        };
      };

    homeManager =
      { osConfig, pkgs, ... }:
      {
        programs.ssh.includes =
          lib.optional pkgs.stdenv.hostPlatform.isDarwin
            osConfig.security.nix-secrets.templates.${sshConfig}.path;
      };
  };
}
