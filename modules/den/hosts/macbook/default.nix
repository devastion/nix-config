{
  ai,
  apps,
  boot,
  dev,
  langs,
  macos,
  ...
}:
{
  den.hosts.aarch64-darwin.macbook = {
    stateVersion = 7;
    displayName = "Macbook Air M5";
    checkout = "/Users/devastion/Repositories/nix-config";
    users.devastion = {
      homeStateVersion = "27.05";
      hasSshKey = true;
    };
  };

  den.aspects = {
    macbook = {
      darwin =
        { host, pkgs, ... }:
        {
          networking.computerName = host.displayName;
          system.defaults.smb = {
            NetBIOSName = "macbook";
            ServerDescription = host.displayName;
          };
          home-manager = {
            backupFileExtension = null;
            backupCommand = "${pkgs.trash-cli}/bin/trash-put";
          };
        };

      includes = [
        ai._
        {
          name = "macbook-apps";
          includes = [ apps._ ];
          excludes = [
            apps.mpv
            apps.zathura
          ];
        }
        boot.remote-unlock
        macos._
        dev.neovide
      ];
    };

    "devastion@macbook" = {
      includes = [
        langs.docker
        langs.make
        langs.typescript
      ];
      homeManager =
        { pkgs, ... }:
        {
          home.packages = [
            pkgs.actionlint
            pkgs.macmon
            pkgs.ouch
          ];
        };
    };
  };
}
