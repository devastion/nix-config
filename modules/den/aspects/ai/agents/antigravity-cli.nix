{ ai, den, ... }:
{
  ai.antigravity-cli = {
    includes = [
      ai.agents
      (den.batteries.unfree [ "antigravity-cli" ])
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
        configDir = "${config.xdg.configHome}/gemini";
        guards = agentGuards;
        deny =
          map (path: "read_file(${path})") (
            guards.secretDirs
            ++ guards.secretFiles
            ++ guards.loginFilesOfOthers "antigravity"
            ++ guards.credentialFiles
            ++ guards.credentialDirs
          )
          ++ [ "write_file(${guards.vitePlusEnv})" ];
        ask = map (command: "command(${command})") (lib.concatMap (rule: rule.antigravity) guards.askFirst);
        globToRegex = lib.replaceStrings [ "." "*" ] [ "\\." "[^/]*" ];
        secretPathRegex = "(^|/)(${lib.concatMapStringsSep "|" globToRegex guards.workspaceSecrets})$";
        denySecretFiles = pkgs.writeShellScript "antigravity-deny-secret-files" ''
          deny='{"decision":"deny","reason":"This file can hold secrets."}'
          input=$(</dev/stdin)
          path=$(${lib.getExe pkgs.jq} -er '.toolCall.args.Path as $path | if $path | startswith("/") then $path else "\(.cwd)/\($path)" end' <<< "$input") ||
            { echo "$deny"; exit; }
          target=$(${lib.getExe' pkgs.coreutils "realpath"} -m -- "$path") || { echo "$deny"; exit; }
          shopt -s nocasematch
          regex=${lib.escapeShellArg secretPathRegex}
          if [[ $path =~ $regex || $target =~ $regex ]]; then
            echo "$deny"
          else
            echo '{}'
          fi
        '';
        worktrunk = config.programs.worktrunk;
        markerHook = fallback: {
          type = "command";
          command = "${lib.getExe worktrunk.package} config plugins antigravity hook || echo ${lib.escapeShellArg (builtins.toJSON fallback)}";
        };
        settings = {
          vimInsertFirst = true;
          enableTerminalSandbox = true;
          toolPermission = "proceed-in-sandbox";
          permissions = { inherit ask deny; };
        }
        // lib.optionalAttrs user.viMode { editorMode = "vim"; };
      in
      {
        programs.antigravity-cli = {
          enable = true;
          package = pkgs.symlinkJoin {
            name = "antigravity-cli-wrapped";
            paths = [ pkgs.antigravity-cli ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram "$out/bin/agy" --add-flags "--gemini_dir=${configDir}"
            '';
          };
          enableMcpIntegration = true;
          context.GEMINI = agentConfig.fullContext;
        };
        home.file = {
          ".gemini/GEMINI.md".target = "${configDir}/GEMINI.md";
          ".gemini/config/mcp_config.json".target = "${configDir}/config/mcp_config.json";
          "${configDir}/config/hooks.json".text = builtins.toJSON (
            {
              deny-secret-files.PreToolUse = [
                {
                  matcher = "read_file|write_file|edit_file";
                  hooks = [
                    {
                      type = "command";
                      command = toString denySecretFiles;
                    }
                  ];
                }
              ];
            }
            // lib.optionalAttrs worktrunk.enable {
              worktrunk = {
                PreInvocation = [ (markerHook { }) ];
                PreToolUse = [
                  {
                    matcher = "ask_question";
                    hooks = [ (markerHook { decision = "allow"; }) ];
                  }
                ];
                Stop = [ (markerHook { }) ];
              };
            }
          );
        };
        home.activation.antigravityCliSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
          lib.hm.generators.mkImpureConfigMerger {
            inherit pkgs;
            format = "json";
            empty = "{}";
            jqOperation = "$dynamic * $static";
            path = "${configDir}/antigravity-cli/settings.json";
            staticSettings = (pkgs.formats.json { }).generate "antigravity-cli-settings.json" settings;
            mode = "600";
          }
        );
      };
  };
}
