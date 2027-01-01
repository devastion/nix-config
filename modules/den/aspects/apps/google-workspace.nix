{
  apps.google-workspace = {
    userSecrets = [
      "google_workspace/oauth_client_id"
      "google_workspace/oauth_client_secret"
    ];

    homeManager =
      {
        lib,
        osConfig,
        pkgs,
        ...
      }:
      let
        read =
          name:
          "$(< ${lib.escapeShellArg osConfig.security.nix-secrets.secrets."google_workspace/${name}".path})";
      in
      {
        home.packages = [
          (pkgs.writeShellScriptBin "gws" ''
            if ! GOOGLE_WORKSPACE_CLI_CLIENT_ID=${read "oauth_client_id"} \
              || ! GOOGLE_WORKSPACE_CLI_CLIENT_SECRET=${read "oauth_client_secret"}; then
              echo "The Google Workspace client ID or secret is unreadable." >&2
              exit 1
            fi
            export GOOGLE_WORKSPACE_CLI_CLIENT_ID GOOGLE_WORKSPACE_CLI_CLIENT_SECRET
            exec ${lib.getExe pkgs.gws} "$@"
          '')
        ];
      };
  };
}
