{ lib, ... }:
let
  static = lib.filterAttrs (_: value: !lib.hasInfix "$" value);
in
{
  system.xdg = {
    homeManager =
      {
        config,
        osConfig,
        pkgs,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
        variables = lib.mapAttrs (_: toString) config.home.sessionVariables;
        appSession =
          static variables
          // static {
            PATH = lib.concatStringsSep ":" (
              config.home.sessionPath
              ++ [
                "${config.home.profileDirectory}/bin"
                "/run/current-system/sw/bin"
                "/nix/var/nix/profiles/default/bin"
                "${osConfig.homebrew.prefix}/bin"
                "/usr/local/bin"
                "/usr/bin"
                "/bin"
                "/usr/sbin"
                "/sbin"
              ]
            );
            TERMINFO_DIRS = lib.replaceStrings [ "$TERMINFO_DIRS\${TERMINFO_DIRS:+:}" ] [ "" ] (
              variables.TERMINFO_DIRS or "$"
            );
          };
      in
      {
        xdg = {
          enable = true;
          localBinInPath = true;
          userDirs = lib.mkIf isDarwin {
            enable = true;
            createDirectories = true;
            setSessionVariables = true;
            videos = "${config.home.homeDirectory}/Movies";
            templates = null;
            extraConfig.SCREENSHOTS = "${config.xdg.userDirs.pictures}/Screenshots";
          };
        };
        home.preferXdgDirectories = true;

        systemd.user.sessionVariables = lib.mkIf isLinux (static variables);

        launchd.agents.session-variables = lib.mkIf isDarwin {
          enable = true;
          config = {
            ProgramArguments = [
              "/bin/launchctl"
              "setenv"
            ]
            ++ lib.concatLists (
              lib.mapAttrsToList (name: value: [
                name
                value
              ]) appSession
            );
            RunAtLoad = true;
          };
        };
      };
  };
}
