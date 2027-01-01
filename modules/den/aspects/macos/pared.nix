{ inputs, ... }:
{
  flake-file.inputs.pared.url = "github:4evy/pared";

  macos.pared.homeManager =
    {
      config,
      inputs',
      lib,
      pkgs,
      ...
    }:
    let
      policy = config.xdg.configFile."pared/policy.json".source;
      state = lib.escapeShellArg "${config.xdg.stateHome}/pared";
      cleanup = pkgs.writeShellApplication {
        name = "pared-cleanup";
        runtimeInputs = [
          config.programs.pared.package
          pkgs.coreutils
          pkgs.diffutils
        ];
        text = ''
          policy=${policy}
          state=${state}
          marker=$state/cleaned-policy.json

          install -d -m 0700 "$state"
          if cmp -s "$policy" "$marker"; then
            exit 0
          fi

          echo "Removing disabled Apple Intelligence models with pared..."
          status=0
          pared models cleanup --policy "$policy" || status=$?
          case $status in
            0) ;;
            3) echo "macOS accepted the removal, but pared can't verify it. It won't be repeated until the policy changes." ;;
            *)
              echo "pared cleanup failed with status $status; the next activation will retry." >&2
              exit 0
              ;;
          esac
          install -m 0600 "$policy" "$marker.tmp"
          mv -f "$marker.tmp" "$marker"
        '';
      };
    in
    {
      imports = [ inputs.pared.homeManagerModules.default ];
      programs.pared = {
        enable = true;
        cleanupOnActivation = false;
        package = inputs'.pared.packages.pared.overrideAttrs {
          sandboxProfile = ''
            (allow file-read* (subpath "/System/Library/UnifiedAssetFramework"))
          '';
        };
        features.photosCleanup = true;
      };
      home.activation.paredCleanup = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${lib.getExe cleanup}
      '';
    };
}
