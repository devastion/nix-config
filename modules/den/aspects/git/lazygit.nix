{
  git.lazygit.persist.home = [ ".local/state/lazygit" ];

  git.lazygit.homeManager =
    {
      config,
      lib,
      pkgs,
      user,
      zshHelpers,
      ...
    }:
    {
      home.packages = [
        (zshHelpers.completion "lazygit" ''
          ${lib.getExe config.programs.lazygit.package} completion zsh |
            sed 's/^compdef _lazygit lazygit$/_lazygit "$@"/'
        '')
      ];
      home.sessionVariables.LG_CONFIG_FILE = lib.concatStringsSep "," [
        "${config.xdg.configHome}/lazygit/config.yml"
        "${config.xdg.configHome}/lazygit/theme.yml"
      ];
      xdg.configFile."lazygit/theme.yml".source =
        "${pkgs.vimPlugins.tokyonight-nvim}/extras/lazygit/${user.theme}.yml";
      programs.lazygit = {
        enable = true;
        settings = {
          gui = {
            nerdFontsVersion = "3";
            showRandomTip = false;
            filterMode = "fuzzy";
            showNumstatInFilesView = true;
            showDivergenceFromBaseBranch = "arrowAndNumber";
          };
          git = {
            diffRenderers = [
              {
                type = "stdinFilter";
                colorArg = "always";
                command = "${lib.getExe config.programs.delta.package} --paging=never";
              }
            ];
          };
          os.editPreset = "nvim-remote";
          promptToReturnFromSubprocess = false;
          customCommands = [
            {
              key = "<c-a>";
              context = "files";
              description = "Absorb staged changes into their commits";
              command = "git absorb --and-rebase";
              output = "log";
            }
            {
              key = "I";
              context = "files";
              description = "Preview image (chafa)";
              command = "${lib.getExe pkgs.chafa} -- {{.SelectedFile.Name | quote}} && printf 'Press enter' && read -r _";
              output = "terminal";
            }
          ];
          update.method = "never";
          disableStartupPopups = true;
        };
      };
    };
}
