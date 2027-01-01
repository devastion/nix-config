{ services, ... }:
let
  port = 8083;
in
{
  services.glance = {
    includes = [ services.caddy ];

    webApps = {
      name = "glance";
      inherit port;
    };

    nixos =
      { host, webApps, ... }:
      {
        stylix.targets.glance.enable = true;
        services.glance = {
          enable = true;
          settings = {
            server.port = port;
            pages = [
              {
                name = "Home";
                columns = [
                  {
                    size = "full";
                    widgets = [
                      { type = "clock"; }
                      {
                        type = "monitor";
                        title = "Apps";
                        sites = map (app: {
                          title = app.name;
                          url = "https://${host.addressOf app}";
                        }) webApps;
                      }
                      {
                        type = "server-stats";
                        servers = [ { type = "local"; } ];
                      }
                    ];
                  }
                ];
              }
            ];
          };
        };
      };
  };
}
