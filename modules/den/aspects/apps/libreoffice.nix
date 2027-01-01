{
  apps.libreoffice = {
    persist.home = [ ".config/libreoffice" ];
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.libreoffice ];
      };
  };
}
