{ lib, network, ... }:
let
  dnsProvider = "cloudflare";
  dnsTokenSecret = "cloudflare/dns_token";
in
{
  services.caddy = {
    includes = [ network.firewall ];
    openPorts = [
      80
      443
      {
        port = 443;
        protocol = "udp";
      }
    ];
    healthProbes =
      { config, pkgs, ... }:
      {
        packages = [ pkgs.curl ];
        script = ''
          for site in ${lib.escapeShellArgs (lib.attrNames config.services.caddy.virtualHosts)}; do
            curl --fail --silent --output /dev/null --max-time 10 --retry 3 --retry-delay 10 --retry-all-errors \
              --resolve "$site:443:127.0.0.1" "https://$site/" || echo "web: $site does not respond"
          done
        '';
      };
    persist.directories = [
      "/var/lib/acme"
      "/var/lib/caddy"
    ];

    nixos =
      {
        config,
        host,
        webApps,
        ...
      }:
      let
        inherit (host) domain;
        byAddress = lib.partition (app: host.addressOf app != null) webApps;
        served = byAddress.right;
        unnamed = map (app: app.name) byAddress.wrong;
        isUnderDomain =
          app:
          domain != null
          && (
            app.fqdn == null
            || (
              lib.hasSuffix ".${domain}" app.fqdn && !(lib.hasInfix "." (lib.removeSuffix ".${domain}" app.fqdn))
            )
          );
        byScope = lib.partition isUnderDomain served;
        certFor = app: if isUnderDomain app then domain else app.fqdn;
        externalFqdns = lib.unique (map (app: app.fqdn) byScope.wrong);
      in
      {
        assertions = [
          {
            assertion = unnamed == [ ];
            message = "services.caddy: set `domain` on host ${host.name}, or an `fqdn` on these web apps: ${lib.concatStringsSep ", " unnamed}.";
          }
        ];

        security.nix-secrets.secrets = lib.mkIf (served != [ ]) {
          ${dnsTokenSecret} = { };
        };

        security.acme = {
          acceptTerms = true;
          defaults = lib.mkIf (served != [ ]) {
            inherit dnsProvider;
            credentialFiles.CLOUDFLARE_DNS_API_TOKEN_FILE =
              config.security.nix-secrets.secrets.${dnsTokenSecret}.path;
          };
          certs =
            lib.optionalAttrs (byScope.right != [ ]) {
              ${domain}.domain = "*.${domain}";
            }
            // lib.genAttrs externalFqdns (_: { });
        };

        services.caddy = {
          enable = true;
          virtualHosts = lib.listToAttrs (
            map (
              app:
              lib.nameValuePair (host.addressOf app) {
                useACMEHost = certFor app;
                extraConfig = "reverse_proxy 127.0.0.1:${toString app.port}";
              }
            ) served
          );
        };
      };
  };
}
