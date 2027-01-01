{ lib, ... }:
{
  services.healthchecks = {
    nixos =
      {
        config,
        healthProbes,
        pkgs,
        ...
      }:
      let
        ping = pkgs.writeShellScript "healthchecks-ping" ''
          url=$(< "$1")$2
          shift 2
          printf 'url = "%s"\n' "$url" \
            | ${pkgs.curl}/bin/curl --fail --silent --show-error --max-time 10 --retry 3 \
              --output /dev/null "$@" --config -
        '';
      in
      {
        _module.args.ping = ping;

        security.nix-secrets.secrets."healthchecks/system" = { };

        systemd.services.healthchecks = {
          description = "Report this machine's health to Healthchecks.io";
          startAt = "*:0/10";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          serviceConfig = {
            Type = "oneshot";
            LoadCredential = "ping-url:${config.security.nix-secrets.secrets."healthchecks/system".path}";
            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectHome = true;
            ProtectSystem = "strict";
            ProtectKernelModules = true;
            ProtectKernelLogs = true;
            ProtectControlGroups = true;
            LockPersonality = true;
            RestrictRealtime = true;
            RestrictSUIDSGID = true;
          };
          path = [ pkgs.gawk ] ++ lib.concatMap (probe: probe.packages) healthProbes;
          script = ''
            problems=$(
              systemctl --failed --plain --no-legend | awk '{ print "failed: " $1 }'
              df --output=target,pcent / /boot | awk 'NR > 1 && $2 + 0 >= 90 { print "disk space: " $1 " " $2 }'
              for battery in /sys/class/power_supply/BAT*; do
                [ "$(cat "$battery/status")" = Discharging ] || continue
                charge=$(cat "$battery/capacity")
                [ "$charge" -gt 20 ] || echo "battery: discharging at $charge%"
              done
              [ "$(readlink -f /run/current-system)" = "$(readlink -f /nix/var/nix/profiles/system)" ] \
                || echo "boot: the running system is not the deployed one"
              ${lib.concatMapStringsSep "\n" (probe: probe.script) healthProbes}
            )
            ${ping} "$CREDENTIALS_DIRECTORY/ping-url" "''${problems:+/fail}" --data-raw "$problems"
          '';
        };
      };
  };
}
