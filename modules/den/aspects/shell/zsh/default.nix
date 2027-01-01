{ lib, ... }:
{
  shell.zsh = {
    persist.home = [
      ".local/share/bak"
      ".local/state/zsh"
    ];
    backupExcludes.home = [ ".local/state/zsh/history*" ];

    provides.to-hosts = {
      os.programs.zsh = {
        enableGlobalCompInit = false;
        histFile = "\${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history";
        promptInit = "";
      };
      darwin.environment.variables.SHELL_SESSIONS_DISABLE = "1";
    };

    homeManager =
      {
        config,
        pkgs,
        user,
        ...
      }:
      let
        zshHelpers = {
          init =
            name: command:
            let
              init = pkgs.runCommand "${name}-init.zsh" { } ''
                export HOME=$TMPDIR
                {
                  ${command}
                } > $out
                [[ -s $out ]]
                ${pkgs.zsh}/bin/zsh -fn $out
              '';
            in
            "source ${init}";
          completion =
            name: command:
            pkgs.runCommand "${name}-zsh-completion" { } ''
              export HOME=$TMPDIR
              dir=$out/share/zsh/site-functions
              mkdir -p "$dir"
              {
                ${command}
              } > "$dir/_${name}"
              head -n 1 "$dir/_${name}" | grep -qE '^#compdef ${name}( |$)'
              ${pkgs.zsh}/bin/zsh -fn "$dir/_${name}"
            '';
        };
        files = ./_files;
        nixValues = {
          autopair = "${pkgs.zsh-autopair}/share/zsh/zsh-autopair/autopair.zsh";
          autosuggestions = "${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh";
          defer = "${pkgs.zsh-defer}/share/zsh-defer/zsh-defer.plugin.zsh";
          fzf-tab = "${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh";
          history-substring-search = "${pkgs.zsh-history-substring-search}/share/zsh-history-substring-search/zsh-history-substring-search.zsh";
          integrations = pkgs.writeText "zsh-integrations.zsh" config.programs.zsh.initContent;
          ls-colors = lib.removePrefix "source " (
            zshHelpers.init "ls-colors" ''
              ${lib.getExe' config.programs.dircolors.package "dircolors"} -b ${config.xdg.configFile.dir_colors.source}
            ''
          );
          muted = config.lib.stylix.colors.withHashtag.base04;
          opener =
            if pkgs.stdenv.hostPlatform.isDarwin then "open" else lib.getExe' pkgs.xdg-utils "xdg-open";
          syntax-highlighting = "${pkgs.zsh-fast-syntax-highlighting}/share/zsh/plugins/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh";
        }
        // lib.optionalAttrs (user.repositoriesDir != null) {
          repositories = "${config.home.homeDirectory}/${user.repositoriesDir}";
        };
      in
      {
        _module.args.zshHelpers = zshHelpers;

        home = {
          packages = [ (lib.lowPrio pkgs.zsh-completions) ];
          shellAliases = {
            q = "exit";
            grep = "grep --color=auto";
            ln = "ln -iv";
            mv = "mv -iv";
            mkdir = "mkdir -pv";
          };
        };
        xdg.cacheFile."fast-syntax-highlighting/secondary_theme.zsh".source =
          "${pkgs.zsh-fast-syntax-highlighting.src}/share/free_theme.zsh";

        home.file."${config.lib.zsh.dotDirRel}/.zshrc".text = lib.mkForce ''
          typeset -gA _zsh_nix=(
            ${lib.concatStringsSep "\n  " (
              lib.mapAttrsToList (name: value: "${name} ${lib.escapeShellArg "${value}"}") nixValues
            )}
          )
          source ${files}/zshrc
        '';

        programs = {
          zsh = {
            enable = true;
            dotDir = "${config.xdg.configHome}/zsh";
            completionInit = "";
            history = {
              path = "${config.xdg.stateHome}/zsh/history";
              size = 100000;
              extended = true;
              expireDuplicatesFirst = true;
              findNoDups = true;
              ignoreAllDups = true;
              saveNoDups = true;
              ignorePatterns = [
                "ls"
                "l"
                "ll"
                "la"
                "cd"
                "pwd"
                "clear"
                "exit"
              ];
            };
            envExtra = "source ${files}/zshenv";
            profileExtra = "source ${files}/zprofile";
            loginExtra = "source ${files}/zlogin";
            logoutExtra = "source ${files}/zlogout";
          };
        };
      };
  };
}
