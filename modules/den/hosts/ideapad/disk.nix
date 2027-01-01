{ inputs, ... }:
{
  flake-file.inputs.disko.url = "github:nix-community/disko";

  den.aspects.ideapad-disk.nixos =
    { host, ... }:
    let
      inherit (host.settings.storage.impermanence)
        cacheStore
        homeSubvolume
        rootSubvolume
        store
        ;
      subvolume = mountpoint: {
        inherit mountpoint;
        mountOptions = [
          "compress=zstd:1"
          "noatime"
        ];
      };
    in
    {
      imports = [ inputs.disko.nixosModules.disko ];

      disko.devices.disk.main = {
        device = "/dev/disk/by-id/nvme-eui.0025388301c45a25";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            luks = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";
                passwordFile = "/tmp/luks-passphrase";
                settings = {
                  allowDiscards = true;
                  crypttabExtraOpts = [
                    "tpm2-device=auto"
                    "tries=0"
                  ];
                };
                content = {
                  type = "btrfs";
                  extraArgs = [ "-f" ];
                  subvolumes = {
                    ${rootSubvolume} = subvolume "/";
                    ${homeSubvolume} = subvolume "/home";
                    "@nix" = subvolume "/nix";
                    "@persist" = subvolume store;
                    "@cache" = subvolume cacheStore;
                  };
                };
              };
            };
          };
        };
      };
    };
}
