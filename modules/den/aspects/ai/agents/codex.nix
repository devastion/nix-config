{ ai, ... }:
{
  ai.codex = {
    includes = [
      ai.agents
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
        worktrunk = config.programs.worktrunk;
        markerHook = action: {
          hooks = [
            {
              type = "command";
              command = "${lib.getExe worktrunk.package} config state marker ${action} || true";
              timeout = 3;
            }
          ];
        };
      in
      {
        programs.codex = {
          enable = true;
          enableMcpIntegration = true;
          mutableSettings = true;
          context =
            agentConfig.context
            + lib.optionalString worktrunk.enable ''

              ${agentConfig.worktreePrompt}
              - The sandbox blocks `wt` commands that write to `.git` or a sibling directory. Request escalation for them on the first try.
            '';
          skills = lib.mkIf worktrunk.enable {
            worktrunk = "${worktrunk.package}/share/skills/worktrunk/worktrunk";
          };
          hooks = lib.mkIf worktrunk.enable {
            UserPromptSubmit = [ (markerHook "set 🤖") ];
            PermissionRequest = [ (markerHook "set 💬") ];
            Stop = [ (markerHook "set 💬") ];
            SessionEnd = [ (markerHook "clear") ];
          };
          rules.guarded = lib.concatMapStrings (
            pattern: ''prefix_rule(pattern = ${pattern}, decision = "prompt")'' + "\n"
          ) (lib.concatMap (rule: lib.toList rule.codex) agentGuards.askFirst);
          settings = {
            approval_policy = "on-request";
            default_permissions = "guarded";
            permissions.guarded = {
              extends = ":workspace";
              filesystem =
                lib.genAttrs (
                  agentGuards.secretDirs
                  ++ agentGuards.secretFiles
                  ++ agentGuards.loginFiles
                  ++ lib.remove agentGuards.githubLogin agentGuards.credentialFiles
                  ++ agentGuards.credentialDirs
                ) (_: "deny")
                // {
                  ${agentGuards.vitePlusEnv} = "read";
                  ":workspace_roots" = lib.genAttrs (map (pattern: "**/${pattern}") agentGuards.workspaceSecrets) (
                    _: "deny"
                  );
                };
            };

            model_reasoning_effort = agentConfig.effort;
            plan_mode_reasoning_effort = "high";
            model_verbosity = "low";
            agents.max_concurrent_threads_per_session = agentConfig.maxSubagents;

            check_for_update_on_startup = false;
            analytics.enabled = false;
            feedback.enabled = false;
            memories = {
              generate_memories = false;
              use_memories = false;
            };

            hide_agent_reasoning = true;
            tui = {
              inherit theme;
              vim_mode_default = user.viMode;
              animations = false;
              auto_recap = true;
              collapse_turn_details = false;
              notification_condition = "unfocused";
              notification_method = "auto";
              notifications = true;
              show_tooltips = false;
              status_line = [
                "model-with-reasoning"
                "current-dir"
                "git-branch"
                "permissions"
                "context-remaining"
              ];
              keymap.composer = {
                submit = "enter";
                queue = "ctrl-enter";
              };
            };
          };
        };
        xdg.configFile."codex/themes/${theme}.tmTheme".source =
          "${pkgs.vimPlugins.tokyonight-nvim}/extras/sublime/${theme}.tmTheme";
      };
  };
}
