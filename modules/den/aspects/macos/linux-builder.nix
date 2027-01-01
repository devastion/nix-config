{
  macos.linux-builder.darwin =
    { pkgs, ... }:
    {
      nix.linux-builder = {
        enable = true;
        package = pkgs.darwin.linux-builder-vz;
        systems = [
          "aarch64-linux"
          "x86_64-linux"
        ];
        config.virtualisation = {
          cores = 4;
          darwin-builder = {
            memorySize = 8192;
            diskSize = 61440;
          };
        };
      };
    };
}
