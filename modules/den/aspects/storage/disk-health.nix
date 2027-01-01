{
  storage.disk-health = {
    healthProbes =
      { pkgs, ... }:
      {
        packages = [
          pkgs.btrfs-progs
          pkgs.smartmontools
        ];
        script = ''
          btrfs device stats --check / > /dev/null || echo "btrfs: read, write or checksum errors"
          smartctl --scan | while read -r disk _; do
            smartctl --health "$disk" > /dev/null || echo "SMART: $disk"
          done
        '';
      };

    nixos.services = {
      btrfs.autoScrub.enable = true;
      smartd.enable = true;
    };
  };
}
