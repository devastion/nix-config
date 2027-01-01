{
  git.gh.persist.home = [ ".config/gh" ];

  git.gh.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.gh = {
        enable = true;
        gitCredentialHelper.enable = false;
        extensions = [
          pkgs.gh-markdown-preview
          pkgs.gh-poi
          pkgs.gh-pr-review
          pkgs.gh-aw
        ];
        settings = {
          git_protocol = "ssh";
          pager = lib.getExe config.programs.delta.package;
          color_labels = "enabled";
          prefer_editor_prompt = "enabled";
          spinner = "disabled";
          telemetry = "disabled";
          aliases.co = "pr checkout";
        };
      };

      programs.git.settings.alias.open = "!gh browse";
      home.sessionVariables.GH_NO_UPDATE_NOTIFIER = "1";
    };
}
