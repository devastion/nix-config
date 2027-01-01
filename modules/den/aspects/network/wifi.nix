{
  network.wifi = {
    persist.directories = [
      "/var/lib/NetworkManager"
      "/etc/NetworkManager/system-connections"
    ];

    nixos =
      { config, ... }:
      {
        security.nix-secrets = {
          secrets = {
            "wifi/ssid" = { };
            "wifi/password" = { };
          };
          templates."wifi.env".content = ''
            WIFI_SSID=${config.security.nix-secrets.secrets."wifi/ssid".templateKey}
            WIFI_PASSWORD=${config.security.nix-secrets.secrets."wifi/password".templateKey}
          '';
        };

        networking.dhcpcd.enable = false;

        networking.networkmanager = {
          enable = true;
          wifi.powersave = false;
          ensureProfiles = {
            environmentFiles = [ config.security.nix-secrets.templates."wifi.env".path ];
            profiles.home = {
              connection = {
                id = "home";
                type = "wifi";
                autoconnect = true;
                autoconnect-retries = 0;
                auth-retries = 0;
              };
              wifi.ssid = "$WIFI_SSID";
              wifi-security = {
                key-mgmt = "wpa-psk";
                psk = "$WIFI_PASSWORD";
              };
            };
          };
        };
      };
  };
}
