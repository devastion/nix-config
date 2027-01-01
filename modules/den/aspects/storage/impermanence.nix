{
  den,
  inputs,
  lib,
  ...
}:
let
  subvolume =
    default: mountPoint:
    lib.mkOption {
      type = lib.types.strMatching "@[A-Za-z0-9_-]+";
      inherit default;
      description = "Btrfs subvolume mounted at ${mountPoint}, which starts empty on every boot.";
    };
in
{
  flake-file.inputs.impermanence.url = "github:nix-community/impermanence";

  storage.impermanence = {
    includes = [
      den.policies.persist-sources
      den.policies.cache-sources
    ];

    settings = {
      rootSubvolume = subvolume "@root" "/";
      homeSubvolume = subvolume "@home" "/home";
      store = lib.mkOption {
        type = lib.types.str;
        default = "/persist";
        description = "Mountpoint for persistent state that is backed up.";
      };
      cacheStore = lib.mkOption {
        type = lib.types.str;
        default = "/cache";
        description = "Mountpoint for regenerable cached state kept across reboots but excluded from backups.";
      };
    };

    nixos =
      {
        cache,
        config,
        host,
        persist,
        pkgs,
        utils,
        ...
      }:
      let
        kept = field: lib.concatMap (entry: entry.value.${field});
        appliesTo = name: entry: !(entry.source ? user) || entry.source.user.name == name;

        inherit (host.settings.storage.impermanence)
          cacheStore
          homeSubvolume
          rootSubvolume
          store
          ;
        subvolumes = "${rootSubvolume} ${homeSubvolume}";
        inherit (config.fileSystems."/") device;
        deviceUnit = "${utils.escapeSystemdPath device}.device";
      in
      {
        imports = [ inputs.impermanence.nixosModules.impermanence ];

        fileSystems = {
          ${store}.neededForBoot = true;
          ${cacheStore}.neededForBoot = true;
          "/home".neededForBoot = true;
        };

        environment.persistence = {
          ${store} = {
            hideMounts = true;
            directories = [
              "/var/lib/nixos"
              "/var/lib/systemd"
              {
                directory = "/var/lib/private";
                mode = "0700";
              }
            ]
            ++ kept "directories" persist;
            files = [ "/etc/machine-id" ];
            users = lib.mapAttrs (name: _: {
              directories = kept "home" (lib.filter (appliesTo name) persist);
            }) host.users;
          };

          ${cacheStore} = {
            hideMounts = true;
            directories = [ "/var/log" ] ++ kept "directories" cache;
            users = lib.mapAttrs (name: _: {
              directories = kept "home" (lib.filter (appliesTo name) cache);
            }) host.users;
          };
        };

        services.openssh.hostKeys = [
          {
            type = "ed25519";
            path = "${store}/etc/ssh/ssh_host_ed25519_key";
          }
        ];

        boot.initrd.systemd = {
          services.erase-root = {
            description = "Start with an empty / and /home";
            wantedBy = [ "initrd.target" ];
            requires = [ deviceUnit ];
            after = [ deviceUnit ];
            before = [
              "sysroot.mount"
              "sysroot-home.mount"
            ];
            requiredBy = [ "sysroot.mount" ];
            unitConfig.DefaultDependencies = false;
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
            };
            path = [
              pkgs.btrfs-progs
              pkgs.coreutils
              pkgs.util-linux
            ];
            script = ''
              top=/run/erase-root
              mkdir -p "$top"
              mount -t btrfs -o subvol=/ ${device} "$top"
              mkdir -p "$top/@old"
              now=$(date +%s)
              for name in ${subvolumes}; do
                if [ -e "$top/$name" ]; then
                  mv "$top/$name" "$top/@old/$name-$now"
                fi
                btrfs subvolume create "$top/$name"
              done
              for old in "$top"/@old/*; do
                [ -e "$old" ] || continue
                if [ $((now - ''${old##*-})) -gt ${toString (14 * 24 * 60 * 60)} ]; then
                  btrfs subvolume delete --recursive "$old" || true
                fi
              done
              umount "$top"
            '';
          };
        };
      };
  };
}
