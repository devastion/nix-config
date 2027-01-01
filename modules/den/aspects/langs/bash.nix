{
  langs.bash.treesitterParsers = "bash";

  langs.bash.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.bash-language-server
        pkgs.shellcheck
      ];
      xdg.configFile.shellcheckrc.source =
        (pkgs.formats.keyValue { listsAsDuplicateKeys = true; }).generate "shellcheckrc"
          {
            enable = [
              "avoid-negated-conditions"
              "avoid-nullary-conditions"
              "check-unassigned-uppercase"
              "deprecate-which"
              "require-double-brackets"
              "useless-use-of-cat"
            ];
            external-sources = true;
            source-path = "SCRIPTDIR";
          };
    };
}
