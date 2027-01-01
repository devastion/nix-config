{ inputs, ... }:
{
  flake-file.inputs.vite-plus = {
    url = "github:voidzero-dev/vite-plus";
    flake = false;
  };

  langs.typescript = {
    treesitterParsers = [
      "css"
      "graphql"
      "html"
      "javascript"
      "jsdoc"
      "scss"
      "styled"
      "tsx"
      "typescript"
    ];
    persist.home = [
      ".config/pnpm"
      ".config/vite-plus"
      ".local/share/npm"
      ".local/share/pnpm"
      ".local/share/vite-plus"
      ".local/state/node"
    ];
    backupExcludes.home = [
      ".local/share/pnpm/store"
      ".local/state/node/history*"
    ];

    provides.to-hosts.darwin = {
      nix-homebrew.taps."voidzero-dev/homebrew-vite-plus" = inputs.vite-plus;
      homebrew.brews = [ "voidzero-dev/vite-plus/vp" ];
    };

    homeManager =
      {
        config,
        lib,
        osConfig,
        pkgs,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin;
        vp = "${osConfig.homebrew.prefix}/bin/vp";
      in
      {
        home = {
          activation.vitePlusDefaults = lib.mkIf isDarwin (
            lib.hm.dag.entryAfter [ "linkGeneration" "installPackages" ] ''
              (
                set +u
                source "${config.home.sessionVariablesPackage}/etc/profile.d/hm-session-vars.sh"
                run "${vp}" env default node@lts pnpm@12
              ) || warnEcho "vite-plus: could not set the default tools; the next activation retries"
            ''
          );
          packages = [
            pkgs.emmet-language-server
            pkgs.typescript
            pkgs.vscode-js-debug
          ]
          ++ lib.optional (!isDarwin) pkgs.nodejs_26;
          sessionPath = [ "${config.xdg.dataHome}/npm/bin" ];
          sessionVariables = {
            NODE_REPL_HISTORY = "${config.xdg.stateHome}/node/history";
          }
          // lib.optionalAttrs isDarwin {
            VP_NODE_MANAGER = "yes";
            VP_PM_MANAGER = "yes";
            VP_SELF_SETUP_NO_MODIFY_PATH = "1";
          };
        };
        programs = {
          npm = {
            enable = true;
            package = null;
            settings = {
              prefix = "${config.xdg.dataHome}/npm";
              cache = "${config.xdg.cacheHome}/npm";
              min-release-age = 3;
              ignore-scripts = true;
              save-exact = true;
              fund = false;
              update-notifier = false;
            };
          };
          pnpm = {
            enable = true;
            package = null;
          };
        };
        xdg.stateFile."node/.keep".text = "";
        xdg.configFile."pnpm/config.yaml".text = ''
          minimumReleaseAge: ${toString (3 * 24 * 60)}
          saveExact: true
          trustPolicy: no-downgrade
          updateNotifier: false
        '';
      };
  };
}
