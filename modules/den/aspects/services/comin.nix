{ inputs, lib, ... }:
let
  signingUsers = [ "devastion" ];
  waitMinutes = 10;
in
{
  flake-file.inputs.comin = {
    url = "github:nlewo/comin";
    inputs = {
      flake-compat.follows = "";
      treefmt-nix.follows = "";
    };
  };

  services.comin = {
    cache.directories = [ "/var/lib/comin" ];
    healthProbes =
      { config, pkgs, ... }:
      let
        cominProblems = pkgs.writeText "comin-problems.jq" ''
          .fetcher.git_repository_status as $git
          | [$git.remotes[]? | .fetch_error_msg, .main.error_msg | select((. // "") != "")] as $errors
          | $errors[],
            (if $errors == [] and $git.selected_commit_should_be_signed and ($git.selected_commit_signed | not)
             then "\($git.selected_commit_id) has no trusted signature" else empty end),
            (.builder.generation | select(.eval_status == "failed") | "evaluation failed"),
            (.builder.generation | select((.build_err // "") != "" and .build_status != "canceled") | "build failed"),
            (.deployer.deployment | select(.status == "failed") | "deployment failed")
          | "comin: \(.)"
        '';
      in
      {
        packages = [
          pkgs.jq
          config.services.comin.package
        ];
        script = ''
          comin_problems() {
            { status=$(comin status --json) && printf %s "$status" | jq --raw-output --from-file ${cominProblems}; } \
              || echo "comin: no status"
          }
          [ -z "$(comin_problems)" ] || { sleep 90; comin_problems; }
        '';
      };

    nixos =
      {
        config,
        host,
        inputs',
        pkgs,
        ...
      }:
      let
        signers = lib.concatMapStrings (
          userName:
          let
            user = host.users.${userName};
          in
          lib.concatMapStrings (key: "${user.email} ${key}\n") (lib.attrValues user.sshKeys)
        ) signingUsers;
      in
      {
        imports = [ inputs.comin.nixosModules.default ];

        security.nix-secrets.secrets."comin/github_token" = { };

        services.comin = {
          enable = true;
          buildAttemptsLimit = 3;
          buildRetryTimer = 300;
          exporter.listen_address = "127.0.0.1";
          grpc.unix_socket_group = "wheel";
          sshAllowedSignersPath = toString (pkgs.writeText "comin-allowed-signers" signers);
          deployConfirmer = {
            mode = "auto";
            autoconfirm_duration = waitMinutes * 60;
          };
          postBuildCommand = lib.getExe (
            pkgs.writeShellApplication {
              name = "comin-notify";
              runtimeInputs = [
                pkgs.coreutils
                pkgs.libnotify
                pkgs.util-linux
              ];
              text = ''
                [ "''${COMIN_STATUS-}" = built ] || exit 0
                for bus in /run/user/*/bus; do
                  [ -S "$bus" ] || continue
                  uid=$(stat --format=%u "$bus")
                  timeout 5 setpriv \
                    --reuid="$uid" --regid=${toString config.users.groups.users.gid} --clear-groups \
                    env DBUS_SESSION_BUS_ADDRESS="unix:path=$bus" \
                    notify-send "System update" \
                    "It will be applied in ${toString waitMinutes} minutes. Apps may restart." || true
                done
              '';
            }
          );
          postDeploymentCommand = lib.getExe (
            pkgs.writeShellApplication {
              name = "comin-boot-entry";
              runtimeInputs = [
                config.nix.package
                pkgs.coreutils
              ];
              text = ''
                [ "''${COMIN_STATUS-}" = "done" ] || exit 0
                [ "''${COMIN_GIT_REF-}" = origin/main ] || exit 0
                system=$(readlink -f /nix/var/nix/profiles/system-profiles/comin)
                nix-env -p /nix/var/nix/profiles/system --set "$system"
                "$system/bin/switch-to-configuration" boot
              '';
            }
          );
          package = inputs'.comin.packages.comin;
          remotes = [
            {
              name = "origin";
              url = "https://github.com/devastion/nix-config.git";
              auth.access_token_path = config.security.nix-secrets.secrets."comin/github_token".path;
            }
          ];
        };
      };
  };
}
