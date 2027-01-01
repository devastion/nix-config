{ inputs, ... }:
{
  flake-file.inputs.lanzaboote = {
    url = "github:nix-community/lanzaboote/v1.2.0";
    inputs.pre-commit.follows = "";
  };

  boot.secure-boot = {
    persist.directories = [
      "/var/lib/pcrlock.d"
      "/var/lib/sbctl"
    ];

    nixos =
      { pkgs, ... }:
      {
        imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

        boot = {
          lanzaboote = {
            enable = true;
            pkiBundle = "/var/lib/sbctl";
            autoGenerateKeys.enable = true;
            configurationLimit = 4;
            bootCounting.initialTries = 3;
            measuredBoot = {
              enable = true;
              pcrs = [
                0
                4
                7
              ];
            };
          };
          loader.systemd-boot.editor = false;
        };

        systemd.targets.boot-complete.after = [ "multi-user.target" ];

        security.tpm2.enable = true;
        environment.systemPackages = [ pkgs.sbctl ];
      };
  };
}
