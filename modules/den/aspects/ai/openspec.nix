{
  ai.openspec.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      configPath = lib.escapeShellArg "${config.xdg.configHome}/openspec/config.json";
      defaults = (pkgs.formats.json { }).generate "openspec-config.json" {
        featureFlags = { };
        profile = "custom";
        telemetry.enabled = false;
        completionTipSeen = true;
        workflows = [
          "propose"
          "explore"
          "new"
          "continue"
          "apply"
          "update"
          "ff"
          "sync"
          "archive"
          "bulk-archive"
          "verify"
          "onboard"
        ];
      };
    in
    {
      home = {
        packages = [ pkgs.openspec ];
        sessionVariables.OPENSPEC_TELEMETRY = "0";
        activation.openspecConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          if [[ ! -e ${configPath} && ! -L ${configPath} ]]; then
            run install -Dm600 ${lib.escapeShellArg defaults} ${configPath}
          fi
        '';
      };
    };
}
