{
  ai,
  inputs,
  lib,
  ...
}:
let
  toolsPrompt = ''
    # Working with Pi's tools

    - Ask questions with `ask_user_question`.
    - Use relevant Agent skills. Delegate with `subagent` for an investigation that would otherwise fill your context: `scout` for read-only recon, `worker` for a bounded edit, `reviewer` for a review, `oracle` for a hard judgment call. Give each a bounded task and the applicable constraints; only `oracle` sees this chat, and none can spawn its own subagents. Verify important findings before acting on them.
    - Consult `oracle` before starting a consequential design or change, and when repeated attempts fail or make no progress. Before reporting risky or multi-file work as done, get one independent review from `reviewer`. Skip second opinions for other work.
    - Locate source with `find` and `grep`, then read only the part you need rather than a whole large file. Before concluding that something doesn't exist, confirm with `rg --hidden` through `bash`. Add `--no-ignore` only when the target may be ignored, and limit it to the relevant path.
    - Call MCP servers from `codemode` scripts: `context7` for version-matched library docs, and `exa`, where available, for anything else current or external.
  '';
in
{
  flake-file.inputs.pi-bolt.url = "github:opensec-git/Pi-Bolt";

  ai.pi = {
    includes = [ ai.agents ];
    userSecrets = "api_keys/anthropic";

    homeManager =
      {
        agentConfig,
        config,
        osConfig,
        pkgs,
        user,
        ...
      }:
      let
        configDir = "${config.xdg.configHome}/pi/agent";
        pi-bolt = inputs.pi-bolt.packages.${pkgs.stdenv.hostPlatform.system}.default;
        anthropicKey = osConfig.security.nix-secrets.secrets."api_keys/anthropic" or null;
        package = pkgs.symlinkJoin {
          name = "${pi-bolt.pname}-wrapped-${pi-bolt.version}";
          inherit (pi-bolt) meta;
          paths = [ pi-bolt ];
          postBuild = ''
            ln -s pi-bolt $out/bin/pi
          '';
        };
      in
      {
        programs.pi-coding-agent = {
          enable = true;
          inherit package;
          inherit configDir;
          settings = {
            inherit (user) theme;
            defaultProvider = "anthropic";
            defaultModel = "claude-opus-5-6";
            defaultThinkingLevel = agentConfig.effort;

            treeFilterMode = "no-tools";
            autocompleteMaxVisible = 8;

            editorPaddingX = 1;
            markdown.mermaid = "final";
            terminal = {
              showTerminalProgress = true;
              imageWidthCells = 80;
            };

            compaction.keepRecentTokens = 24000;

            notices = {
              cacheMisses = true;
              cacheWarming = true;
              compactionCosts = true;
            };

            warnings.anthropicExtraUsage = false;
            enabledModels = [
              "claude-opus-5-6"
              "claude-sonnet-5-6"
              "claude-haiku-5-5"
              "claude-fable-5-2"
            ];
            subagents = {
              defaultInheritGlobalContext = true;
              agentOverrides = {
                scout.model = "anthropic/claude-haiku-5-5";
                worker.model = "anthropic/claude-sonnet-5-6";
                reviewer.model = "anthropic/claude-opus-5-6";
                oracle.model = "anthropic/claude-opus-5-6";
              };
            };
            piVim = lib.mkIf user.viMode {
              clipboardMirror = "all";
              historyNavigation = true;
              exCommand = {
                piDispatch = true;
                copyInputToClipboard = false;
              };
              cursorShape = {
                insert = "bar";
                normal = "block";
              };
              labelPosition = "bottom-right";
              modeColors = {
                insert = "borderMuted";
                normal = "borderAccent";
                visual = "customMessageLabel";
                ex = "warning";
              };
              borderSync = {
                insert = "host";
                normal = "host";
                visual = "host";
                ex = "host";
              };
              labelSync = {
                insert = "mode";
                normal = "mode";
                visual = "mode";
                ex = "mode";
              };
            };
            defaultTools = [ "+codemode" ];
            npmCommand = [
              "npm"
              "--min-release-age=1"
            ];
            packages = [
              "npm:@juicesharp/rpiv-ask-user-question@2.16.0"
              "npm:@juicesharp/rpiv-todo@2.16.0"
              "npm:pi-subagents@0.91.0"
            ]
            ++ lib.optional user.viMode "npm:pi-vim@0.16.0";
          };
          inherit (agentConfig) context;
          appendSystem =
            toolsPrompt
            + "- At most ${toString agentConfig.maxSubagents} subagents run at once.\n"
            + lib.optionalString config.programs.worktrunk.enable "\n${agentConfig.worktreePrompt}";
          models.providers.anthropic.apiKey = lib.mkIf (
            anthropicKey != null
          ) "!cat ${lib.escapeShellArg anthropicKey.path}";
          models.providers.anthropic.modelOverrides = {
            "claude-opus-5-6".contextWindow = 400000;
            "claude-sonnet-5-6".contextWindow = 300000;
            "claude-haiku-5-5".contextWindow = 200000;
            "claude-fable-5-2".contextWindow = 400000;
          };
          keybindings = {
            "app.model.select" = [ ];
            "app.models.toggleProvider" = [ "alt+p" ];
            "app.session.delete" = [ "ctrl+x" ];
            "app.session.toggleNamedFilter" = [ "alt+n" ];
            "app.session.togglePath" = [ "alt+p" ];
            "app.tree.filter.default" = [ "alt+d" ];
            "app.tree.filter.labeledOnly" = [ ];
            "app.tree.filter.userOnly" = [ "alt+u" ];
            "tui.select.down" = [
              "down"
              "ctrl+n"
              "ctrl+j"
            ];
            "tui.select.pageDown" = [
              "pageDown"
              "ctrl+d"
              "ctrl+f"
            ];
            "tui.select.pageUp" = [
              "pageUp"
              "ctrl+u"
              "ctrl+b"
            ];
            "tui.select.up" = [
              "up"
              "ctrl+p"
              "ctrl+k"
            ];
            "tui.altScreen.halfPageDown" = [ "alt+shift+j" ];
            "tui.altScreen.halfPageUp" = [ "alt+shift+k" ];
            "tui.altScreen.lineDown" = [ "alt+j" ];
            "tui.altScreen.lineUp" = [ "alt+k" ];
            "tui.altScreen.top" = [
              "ctrl+home"
              "alt+g"
            ];
            "tui.altScreen.bottom" = [
              "ctrl+end"
              "alt+shift+g"
            ];
          };
        };
        xdg.configFile = {
          "rpiv-ask-user-question/config.json".text = builtins.toJSON {
            guidance.promptSnippet = "Ask before guessing when a decision changes what gets built";
          };
          "rpiv-todo/config.json".text = builtins.toJSON { maxWidgetLines = 8; };
        };
        home = {
          sessionVariables.PI_SUBAGENT_PI_BINARY = "pi-bolt";
          file = {
            "${configDir}/themes/${user.theme}.json".source =
              pkgs.runCommandLocal "pi-theme.json" { nativeBuildInputs = [ pkgs.jq ]; }
                ''
                  jq --arg name ${user.theme} '.name = $name | .colors += {
                    borderMuted: "#737aa2",
                    mdCodeBlock: "#9ece6a",
                    toolDiffAdded: "#9ece6a",
                    toolDiffRemoved: "#f7768e",
                    toolDiffContext: "#a9b1d6"
                  }' ${pkgs.vimPlugins.tokyonight-nvim}/extras/pi/${user.theme}.json > $out
                '';
            "${configDir}/mcp.json".source = config.xdg.configFile."mcp/mcp.json".source;
            "${configDir}/extensions/subagent/config.json".text = builtins.toJSON {
              globalConcurrencyLimit = agentConfig.maxSubagents;
              maxActiveAsyncRunsPerSession = agentConfig.maxSubagents;
              maxSubagentDepth = 1;
            };
            "${configDir}/extensions/worktrunk.ts" = lib.mkIf config.programs.worktrunk.enable {
              source = pkgs.runCommand "worktrunk-pi-extension.ts" { nativeBuildInputs = [ pkgs.git ]; } ''
                export HOME=$TMPDIR PI_CODING_AGENT_DIR=$TMPDIR/pi
                ${lib.getExe config.programs.worktrunk.package} --yes config plugins pi install
                cp "$PI_CODING_AGENT_DIR/extensions/worktrunk.ts" $out
              '';
            };
          };
        };
      };
  };
}
