{
  den,
  lib,
  services,
  ...
}:
{
  services.restic = {
    includes = [
      den.policies.backup-exclude-sources
      services.healthchecks
    ];
    cache.directories = [ "/var/cache/restic-backups-gdrive" ];
    nixos =
      {
        backupExcludes,
        config,
        host,
        ping,
        ...
      }:
      let
        inherit (config.security.nix-secrets) secrets;
        inherit (host.settings.storage.impermanence) store;
        tag = "nix-config";
        collectedExcludes = lib.concatMap (
          entry:
          let
            userPart = if entry.source ? user then entry.source.user.userName else "*";
          in
          map (p: "${store}${p}") entry.value.system
          ++ map (p: "${store}/home/${userPart}/${p}") entry.value.home
        ) backupExcludes;
      in
      {
        security.nix-secrets.secrets = {
          "restic/repository" = { };
          "restic/password" = { };
          "restic/rclone_config" = { };
          "healthchecks/restic" = { };
        };

        services.restic.backups.gdrive = {
          repositoryFile = secrets."restic/repository".path;
          passwordFile = secrets."restic/password".path;
          rcloneConfigFile = secrets."restic/rclone_config".path;
          paths = [ store ];
          exclude = lib.unique (
            config.security.nix-secrets.identityPaths
            ++ [
              "node_modules"
              ".direnv"
            ]
            ++ collectedExcludes
          );
          extraBackupArgs = [ "--tag=${tag}" ];
          checkOpts = [
            "--retry-lock=1h"
            "--read-data-subset=1%"
          ];
          pruneOpts = [
            "--retry-lock=1h"
            "--tag=${tag}"
            "--keep-daily=7"
            "--keep-weekly=4"
            "--keep-monthly=6"
          ];
          backupCleanupCommand = ''
            [ "$SERVICE_RESULT" = success ] && result= || result=/fail
            ${ping} ${secrets."healthchecks/restic".path} "$result" || true
          '';
          timerConfig = {
            OnCalendar = "03:00";
            Persistent = true;
          };
        };
      };
  };
}
