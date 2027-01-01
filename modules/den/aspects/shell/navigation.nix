{
  shell.navigation = {
    persist.home = [
      ".local/share/direnv"
      ".local/share/zoxide"
    ];

    homeManager =
      {
        config,
        lib,
        pkgs,
        user,
        zshHelpers,
        ...
      }:
      let
        inherit (zshHelpers) init;
        resolveSymlinks = "1";
      in
      {
        home.sessionVariables = {
          EZA_CONFIG_DIR = "${config.xdg.configHome}/eza";
          EZA_MIN_LUMINANCE = "30";
          _ZO_DATA_DIR = "${config.xdg.dataHome}/zoxide";
          _ZO_EXCLUDE_DIRS = lib.concatStringsSep ":" (
            [
              "/tmp"
              "/tmp/*"
            ]
            ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
              "/private/tmp"
              "/private/tmp/*"
              "/private/var/folders/*"
            ]
            ++ [
              "/nix/store/*"
              config.home.homeDirectory
            ]
          );
          _ZO_RESOLVE_SYMLINKS = resolveSymlinks;
          _ZO_FZF_OPTS = lib.concatStringsSep " " (
            lib.optional config.programs.fzf.enable config.home.sessionVariables.FZF_DEFAULT_OPTS
            ++ [
              "--exact"
              "--no-sort"
              "--keep-right"
              "--exit-0"
              "--select-1"
              "--preview='eza --tree --level=2 --color=always --icons=auto -- {2..}'"
              "--preview-window=right:50%,border-left"
            ]
          );
        };

        programs = {
          direnv = {
            enable = true;
            enableZshIntegration = false;
            nix-direnv.enable = true;
            silent = true;
          };
          eza = {
            enable = true;
            enableBashIntegration = false;
            enableZshIntegration = false;
            theme = "${pkgs.vimPlugins.tokyonight-nvim}/extras/eza/${user.theme}.yml";
          };
          fd = {
            enable = true;
            hidden = true;
            ignores = [
              ".git/"
              "node_modules/"
              ".direnv/"
              ".devenv/"
              "__pycache__/"
              ".venv/"
              "result"
              "result-*"
            ];
          };
          zoxide = {
            enable = true;
            enableZshIntegration = false;
          };
          zsh.initContent = lib.mkMerge [
            (init "direnv" "${lib.getExe config.programs.direnv.package} hook zsh")
            (lib.mkOrder 851 (
              init "zoxide" ''
                export _ZO_RESOLVE_SYMLINKS=${resolveSymlinks}
                ${lib.getExe config.programs.zoxide.package} init zsh
              ''
            ))
          ];
        };
      };
  };
}
