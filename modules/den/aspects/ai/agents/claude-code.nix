{
  ai,
  den,
  ...
}:
{
  ai.claude-code = {
    includes = [
      ai.agents
      (den.batteries.unfree [ "claude-code" ])
    ];
    homeManager =
      {
        agentConfig,
        agentGuards,
        config,
        lib,
        pkgs,
        user,
        ...
      }:
      let
        inherit (user) theme;
        guards = agentGuards;
        permissions = {
          deny =
            map (pattern: "Read(${pattern})") (
              map (pattern: "//**/${pattern}") guards.workspaceSecretFiles
              ++ map (pattern: "**/${pattern}") guards.workspaceSecrets
              ++ map (
                dir: "${lib.replaceStrings [ config.home.homeDirectory ] [ "~" ] dir}/**"
              ) guards.userSecretDirs
              ++ map (path: "/${path}") (
                guards.secretFiles ++ guards.loginFilesOfOthers "claude" ++ guards.credentialFiles
              )
              ++ map (dir: "/${dir}/**") (guards.systemSecretDirs ++ guards.credentialDirs)
            )
            ++ [ "Edit(/${guards.vitePlusEnv})" ];
          ask = map (command: "Bash(${command})") (lib.concatMap (rule: rule.claude) guards.askFirst);
        };
        worktrunk = config.programs.worktrunk;
        wtDiff = pkgs.runCommandLocal "worktrunk-wt-diff" { nativeBuildInputs = [ pkgs.jq ]; } ''
          plugin=${worktrunk.package.src}/plugins/worktrunk
          mkdir -p $out/.claude-plugin $out/hooks
          jq 'del(.icon) | .description = "Worktrunk /wt-diff pane"' \
            $plugin/.claude-plugin/plugin.json > $out/.claude-plugin/plugin.json
          jq '{ modules, hooks: {} }' $plugin/hooks/hooks.json > $out/hooks/hooks.json
          cp $plugin/hooks/*.ts $plugin/hooks/*.tsx $out/hooks/
          cp -r $plugin/types $out/types
        '';
        customTheme =
          let
            colors = config.lib.stylix.colors.withHashtag;
            inherit (colors)
              base00
              base01
              base02
              base03
              base04
              base05
              ;
            red = colors.base08;
            orange = colors.base09;
            yellow = colors.base0A;
            green = colors.base0B;
            cyan = colors.base0C;
            blue = colors.base0D;
            magenta = colors.base0E;
            backgroundDark = "#16161e";
            redBright = "#ff899d";
            orangeBright = "#ffbb92";
            yellowBright = "#faba4a";
            greenBright = "#9fe044";
            cyanBright = "#a4daff";
            blueBright = "#8db0ff";
            magentaBright = "#c7a9ff";
          in
          {
            name = "Tokyo Night";
            base = "dark";
            overrides = {
              autoAccept = magenta;
              bashBorder = red;
              bashMessageBackgroundColor = backgroundDark;
              blue_FOR_SUBAGENTS_ONLY = blue;
              briefLabelClaude = orange;
              briefLabelYou = blue;
              claude = orange;
              claudeShimmer = orangeBright;
              clawd_body = orange;
              composerSidebarBackground = backgroundDark;
              cyan_FOR_SUBAGENTS_ONLY = cyan;
              diffAdded = "#243e4a";
              diffAddedDimmed = "#1f2d38";
              diffAddedWord = "#2c5a66";
              diffRemoved = "#4a272f";
              diffRemovedDimmed = "#32212b";
              diffRemovedWord = "#713137";
              effortUltra = magenta;
              error = red;
              fastMode = yellow;
              fastModeShimmer = yellowBright;
              green_FOR_SUBAGENTS_ONLY = green;
              ide = blue;
              inactive = base04;
              inactiveShimmer = "#a9b1d6";
              inverseText = base00;
              memoryBackgroundColor = backgroundDark;
              merged = magenta;
              orange_FOR_SUBAGENTS_ONLY = orange;
              permission = magenta;
              permissionShimmer = magentaBright;
              pink_FOR_SUBAGENTS_ONLY = "#ff007c";
              planMode = cyan;
              promptBorder = base03;
              promptBorderShimmer = base04;
              purple_FOR_SUBAGENTS_ONLY = "#9d7cd8";
              rainbow_blue = cyan;
              rainbow_blue_shimmer = cyanBright;
              rainbow_green = green;
              rainbow_green_shimmer = greenBright;
              rainbow_indigo = blue;
              rainbow_indigo_shimmer = blueBright;
              rainbow_orange = orange;
              rainbow_orange_shimmer = orangeBright;
              rainbow_red = red;
              rainbow_red_shimmer = redBright;
              rainbow_violet = magenta;
              rainbow_violet_shimmer = magentaBright;
              rainbow_yellow = yellow;
              rainbow_yellow_shimmer = yellowBright;
              rate_limit_empty = base01;
              rate_limit_fill = blue;
              red_FOR_SUBAGENTS_ONLY = red;
              remember = cyan;
              selectionBg = base02;
              subtle = base03;
              success = green;
              suggestion = blue;
              text = base05;
              userMessageBackground = base01;
              userMessageBackgroundHover = "#343a55";
              warning = yellow;
              warningShimmer = yellowBright;
              yellow_FOR_SUBAGENTS_ONLY = yellow;
            };
          };
      in
      {
        programs = {
          worktrunk.claudeCodeIntegration = {
            enable = true;
            configurationSkill = true;
          };
          claude-code = {
            enable = true;
            enableMcpIntegration = true;
            mutableSettings = true;
            context = agentConfig.fullContext;
            plugins = lib.mkIf worktrunk.enable { wt-diff = wtDiff; };
            settings = {
              theme = "custom:${theme}";
              outputStyle = "Concise";
              editorMode = if user.viMode then "vim" else "normal";
              vimInsertModeRemaps.jj = "<Esc>";
              language = "English";
              effortLevel = agentConfig.effort;
              attribution = false;

              autoCompactEnabled = true;
              autoMemoryEnabled = false;
              fileCheckpointingEnabled = true;
              respectGitignore = true;

              bashEditDiffEnabled = true;
              prefersReducedMotion = true;
              promptSuggestionEnabled = false;
              showThinkingSummaries = false;
              showTurnDuration = true;
              spinnerTipsEnabled = false;
              terminalProgressBarEnabled = true;
              env = {
                CLAUDE_CODE_TMUX_TRUECOLOR = "1";
                DISABLE_AUTOUPDATER = "1";
              };

              sandbox = {
                enabled = true;
                excludedCommands = [
                  "gh *"
                  "gws *"
                ];
                filesystem.denyRead = guards.secretDirs ++ guards.secretFiles ++ guards.loginFilesOfOthers "claude";
              };
              inherit permissions;
              hooks.StopFailure = lib.mkIf worktrunk.enable [
                {
                  hooks = [
                    {
                      type = "command";
                      command = "${lib.getExe worktrunk.package} config plugins claude hook || true";
                    }
                  ];
                }
              ];
            };
          };
        };
        home.file."${config.programs.claude-code.configDir}/themes/${theme}.json".text =
          builtins.toJSON customTheme;
      };
  };
}
