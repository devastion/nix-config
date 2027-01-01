{
  git.delta.homeManager =
    {
      pkgs,
      user,
      ...
    }:
    let
      inherit (user) theme;
    in
    {
      programs = {
        git.includes = [
          { path = "${pkgs.vimPlugins.tokyonight-nvim}/extras/delta/${theme}.gitconfig"; }
        ];
        delta = {
          enable = true;
          enableGitIntegration = true;
          options = {
            navigate = true;
            line-numbers = true;
            hyperlinks = true;
            side-by-side = 160;
            zero-style = "dim syntax";
            true-color = "always";
            width = "variable";
            file-added-label = "[+]";
            file-copied-label = "[*]";
            file-modified-label = "[!]";
            file-removed-label = "[-]";
            file-renamed-label = "[>]";
            dark = true;
            syntax-theme = theme;
          };
        };
      };
    };
}
