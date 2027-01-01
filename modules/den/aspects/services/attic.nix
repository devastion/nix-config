{ lib, services, ... }:
let
  name = "attic";
  port = 8084;
  listen = "127.0.0.1:${toString port}";
  app = host: {
    inherit name port;
    inherit (host.settings.services.attic) fqdn;
  };
in
{
  services.attic = {
    includes = [ services.caddy ];

    settings.fqdn = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Explicit FQDN for Attic (defaults to attic.<host.domain>).";
    };

    backupExcludes.system = [ "/var/lib/private/atticd" ];

    webApps = { host, ... }: app host;

    nixos =
      { config, host, ... }:
      let
        address = host.addressOf (app host);
      in
      {
        security.nix-secrets.secrets."attic/env".restartUnits = [ "atticd.service" ];

        systemd.services.atticd.startLimitIntervalSec = 300;

        services.atticd = {
          enable = true;
          environmentFile = config.security.nix-secrets.secrets."attic/env".path;
          settings = {
            inherit listen;
            allowed-hosts = [
              listen
              address
            ];
            api-endpoint = "https://${address}/";
            garbage-collection.default-retention-period = "30 days";
          };
        };
      };
  };
}
