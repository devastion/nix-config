{
  shell.text = {
    persist.home = [ ".local/state/less" ];
    backupExcludes.home = [ ".local/state/less/history*" ];

    homeManager =
      {
        config,
        pkgs,
        user,
        ...
      }:
      let
        inherit (user) theme;
        inherit (config.lib.stylix) colors;
        rgb = base: "0x${colors."${base}-hex-r"},0x${colors."${base}-hex-g"},0x${colors."${base}-hex-b"}";
      in
      {
        home.sessionVariables = {
          PAGER = "less";
          LESSCHARSET = "utf-8";
          LESSHISTFILE = "${config.xdg.stateHome}/less/history";
          LESS_SHELL_LINES = "10";
        };
        xdg.stateFile."less/.keep".text = "";

        programs = {
          bat = {
            enable = true;
            config = {
              inherit theme;
              style = "numbers,changes,header";
            };
            themes.${theme} = {
              src = pkgs.vimPlugins.tokyonight-nvim;
              file = "extras/sublime/${theme}.tmTheme";
            };
          };
          grep = {
            enable = true;
            colors = {
              ms = "01;33";
              mc = "01;33";
              fn = "34";
              ln = "36";
              bn = "32";
              se = "36";
            };
          };
          jq = {
            enable = true;
            colors = {
              null = "0;90";
              false = "0;31";
              true = "0;32";
              numbers = "0;36";
              strings = "0;32";
              arrays = "0;37";
              objects = "0;37";
              objectKeys = "1;34";
            };
          };
          less = {
            enable = true;
            options = {
              hilite-search = true;
              ignore-case = true;
              long-prompt = true;
              RAW-CONTROL-CHARS = true;
              use-color = true;
              chop-long-lines = true;
              hilite-unread = true;
              window = -4;
              incsearch = true;
              mouse = true;
              quit-if-one-screen = true;
              no-histdups = true;
            };
            config = ''
              #command
              H help
              h left-scroll
              l right-scroll
              J forw-screen
              K back-screen
              \16 forw-line
              \20 back-line
            '';
          };
          ripgrep = {
            enable = true;
            arguments = [
              "--colors=path:fg:${rgb "base0D"}"
              "--colors=line:fg:${rgb "base0C"}"
              "--colors=column:fg:${rgb "base0C"}"
              "--colors=match:fg:${rgb "base0A"}"
              "--colors=match:style:bold"
              "--hyperlink-format=default"
              "--smart-case"
              "--hidden"
              "--glob=!.git"
              "--max-columns=200"
              "--max-columns-preview"
            ];
          };
        };
      };
  };
}
