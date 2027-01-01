{
  ai.stitch = {
    userSecrets = "api_keys/stitch";

    homeManager =
      { lib, osConfig, ... }:
      let
        keyFile = lib.escapeShellArg osConfig.security.nix-secrets.secrets."api_keys/stitch".path;
      in
      {
        home.sessionVariablesExtra = ''
          if [ -r ${keyFile} ]; then
            STITCH_API_KEY="$(cat ${keyFile})"
            export STITCH_API_KEY
          fi
        '';
      };
  };
}
