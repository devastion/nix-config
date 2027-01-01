{ lib, ... }:
{
  apps.mpv = {
    persist.home = [ ".local/state/mpv" ];
    homeManager =
      { config, pkgs, ... }:
      {
        stylix.targets.mpv.enable = true;
        programs.mpv = {
          enable = true;
          scripts = lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.mpvScripts.mpris ];
          config = {
            hwdec = "auto-safe";
            autofit-larger = "90%x90%";
            keep-open = true;
            save-position-on-quit = true;
            autocreate-playlist = "filter";
            sub-auto = "fuzzy";
            audio-file-auto = "fuzzy";
            ytdl-format = "bestvideo[height<=?1440]+bestaudio/best";
            screenshot-format = "png";
            screenshot-directory = "${config.home.homeDirectory}/Pictures/mpv";
            screenshot-template = "%F-%wH.%wM.%wS.%wT";
          };
        };
      };
  };
}
