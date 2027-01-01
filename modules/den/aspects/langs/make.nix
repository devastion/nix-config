{ lib, ... }:
{
  langs.make.treesitterParsers = "make";

  langs.make.homeManager =
    { pkgs, zshHelpers, ... }:
    {
      home.packages = [
        pkgs.checkmake
        (zshHelpers.completion "checkmake" "${lib.getExe pkgs.checkmake} completion zsh")
      ];
    };
}
