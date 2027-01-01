{ lib, ... }:
{
  apps.zathura = {
    persist.home = [ ".local/share/zathura" ];
    homeManager =
      { pkgs, user, ... }:
      {
        programs.zathura = {
          enable = true;
          extraConfig = "include ${pkgs.vimPlugins.tokyonight-nvim}/extras/zathura/${user.theme}.zathurarc";
          options = {
            guioptions = "v";
            adjust-open = "width";
            statusbar-basename = true;
            render-loading = false;
            scroll-step = 120;
            selection-clipboard = "clipboard";
            highlight-color = "rgba(224,175,104,0.5)";
            highlight-active-color = "rgba(158,206,106,0.5)";
          }
          // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            sandbox = "strict";
          };
        };
      };
  };
}
