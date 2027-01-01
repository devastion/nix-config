{ lib, ... }:
{
  network.tailscale = {
    persist.directories = [ "/var/lib/tailscale" ];
    openPorts = [
      {
        port = 41641;
        protocol = "udp";
      }
    ];
    settings = {
      lanAddress = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Fixed address on the home network, which Tailscale makes reachable from elsewhere.";
      };
    };

    homebrewCasks = [
      {
        name = "tailscale-app";
        args.appdir = "/Applications";
      }
    ];

    nixos =
      { host, ... }:
      let
        inherit (host.settings.network.tailscale) lanAddress;
      in
      {
        services.tailscale = {
          enable = true;
        }
        // lib.optionalAttrs (lanAddress != null) {
          useRoutingFeatures = "server";
          extraSetFlags = [ "--advertise-routes=${lanAddress}/32" ];
        };
      };
  };
}
