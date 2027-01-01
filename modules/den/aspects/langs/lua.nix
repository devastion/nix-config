let
  styluaSettings = {
    column_width = 80;
    indent_type = "Spaces";
    indent_width = 2;
    quote_style = "AutoPreferSingle";
    collapse_simple_statement = "ConditionalOnly";
    sort_requires.enabled = true;
  };
in
{
  _module.args = { inherit styluaSettings; };

  langs.lua.treesitterParsers = [
    "lua"
    "luadoc"
    "luap"
  ];

  langs.lua.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.emmylua-ls
        pkgs.emmylua-check
        pkgs.emmylua-doc-cli
        pkgs.selene
        pkgs.lua51Packages.busted
      ];
      programs.stylua = {
        enable = true;
        settings = styluaSettings;
      };
    };
}
