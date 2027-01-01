{ services, ... }:
{
  services.vulnix = {
    includes = [ services.healthchecks ];

    nixos =
      {
        config,
        pkgs,
        ping,
        ...
      }:
      {
        security.nix-secrets.secrets."healthchecks/vulnix" = { };

        systemd.services.vulnix = {
          description = "Scan the running system for known vulnerabilities";
          startAt = "weekly";
          after = [ "network-online.target" ];
          wants = [ "network-online.target" ];
          startLimitIntervalSec = 24 * 60 * 60;
          startLimitBurst = 4;
          path = [
            config.nix.package
            pkgs.jq
            pkgs.vulnix
          ];
          serviceConfig = {
            Type = "oneshot";
            Restart = "on-failure";
            RestartSec = "1h";
            DynamicUser = true;
            CacheDirectory = "vulnix";
            StateDirectory = "vulnix";
            LoadCredential = "ping-url:${config.security.nix-secrets.secrets."healthchecks/vulnix".path}";
            Nice = 19;
            IOSchedulingClass = "idle";
            NoNewPrivileges = true;
            PrivateDevices = true;
            PrivateTmp = true;
            ProtectHome = true;
            ProtectSystem = "strict";
          };
          script = ''
            set -o pipefail
            cd "$STATE_DIRECTORY"
            status=0
            vulnix --system --json --cache-dir "$CACHE_DIRECTORY" > scan.json || status=$?
            [ "$status" = 0 ] || [ "$status" = 2 ] || exit 1
            jq --exit-status 'type == "array"' scan.json > /dev/null
            jq --raw-output '.[] | .pname as $name | .affected_by[] | "\($name) \(.)"' scan.json \
              | LC_ALL=C sort --unique > found
            touch known
            LC_ALL=C comm -13 known found > new
            [ -s new ] && result=/fail || result=
            ${ping} "$CREDENTIALS_DIRECTORY/ping-url" "$result" --data-binary @new
            mv found known
          '';
        };
        systemd.timers.vulnix.timerConfig = {
          Persistent = true;
          RandomizedDelaySec = "1h";
        };
        environment.systemPackages = [ pkgs.vulnix ];
      };
  };
}
