{ inputs, lib, ... }:
{
  flake-file.inputs.nix-homebrew.url = "github:zhaofengli/nix-homebrew";

  macos.homebrew = {
    homebrewCasks = [ "bitwarden" ];

    darwin =
      { config, homebrewCasks, ... }:
      let
        inherit (config.system) primaryUser;
        inherit (config.homebrew) prefix;
        inherit (config.users.users.${primaryUser}) home;
      in
      {
        imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];
        nix-homebrew = {
          enable = true;
          user = primaryUser;
          mutableTaps = false;
          enableZshIntegration = false;
          extraEnv = {
            HOMEBREW_BAT = "1";
            HOMEBREW_DISPLAY_INSTALL_TIMES = "1";
            HOMEBREW_FORCE_API_AUTO_UPDATE = "1";
            HOMEBREW_NO_ANALYTICS = "1";
            HOMEBREW_NO_EMOJI = "1";
            HOMEBREW_NO_ENV_HINTS = "1";
            HOMEBREW_NO_INSECURE_REDIRECT = "1";
            HOMEBREW_VERIFY_ATTESTATIONS = "1";
            HOMEBREW_XDG_CONFIG_HOME = "${home}/.config";
          };
        };
        programs.zsh.interactiveShellInit = ''
          export HOMEBREW_PREFIX="${prefix}"
          fpath+=("${prefix}/share/zsh/site-functions")
          export PATH="''${PATH:+$PATH:}${prefix}/bin:${prefix}/sbin"
        '';
        homebrew = {
          enable = true;
          taps = lib.attrNames config.nix-homebrew.taps;
          casks = homebrewCasks;
          onActivation = {
            cleanup = "uninstall";
            upgrade = true;
          };
          caskArgs.require_sha = true;
          caskArgs.appdir = "${home}/Applications";
        };
      };
  };
}
