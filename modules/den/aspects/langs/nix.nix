{
  langs.nix.treesitterParsers = "nix";

  langs.nix.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.nixd
        pkgs.nixfmt
        pkgs.statix
        pkgs.deadnix
        pkgs.nix-unit
      ];
    };
}
