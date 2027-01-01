{
  apps,
  boot,
  den,
  desktop,
  network,
  services,
  storage,
  system,
  ...
}:
{
  den.hosts.x86_64-linux.ideapad = {
    stateVersion = "27.05";
    domain = "home.devastion.com";
    users.devastion.homeStateVersion = "27.05";
    settings = {
      network = {
        firewall.lanInterfaces = [ "wlo1" ];
        tailscale.lanAddress = "192.168.1.10";
      };
      shell.nix-tools.smallDatabase = true;
      services.attic.fqdn = "attic.devastion.com";
      system.nix = {
        maxJobs = 2;
        cores = 2;
        daemonMemoryHigh = "3G";
      };
    };
  };

  den.aspects = {
    ideapad = {
      includes = [
        den.aspects.ideapad-disk
        den.aspects.ideapad-hardware
        {
          name = "ideapad-apps";
          includes = [ apps._ ];
          excludes = [ apps.google-workspace ];
        }
        boot.remote-unlock
        boot.secure-boot
        desktop.gnome
        services.attic
        services.comin
        services.glance
        services.healthchecks
        services.restic
        services.vulnix
        storage.disk-health
        storage.impermanence
        network.ssh-server
        network.wifi
        system.linux
      ];

      nixos =
        { host, ... }:
        {
          hardware.facter.reportPath = ./facter.json;

          security.nix-secrets.identityPaths = [
            "${host.settings.storage.impermanence.store}/etc/sops-nix-key"
          ];
        };
    };

    "devastion@ideapad".homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.libnotify
          pkgs.lsof
          pkgs.ncdu
          pkgs.unzip
          pkgs.xxd
        ];
        home.shellAliases.ncdu-local = "ncdu -x -r";
      };
  };
}
