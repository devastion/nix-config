{
  dev.neovide.homeManager =
    { config, ... }:
    {
      programs.neovide = {
        enable = true;
        settings = {
          font = {
            normal = [ config.stylix.fonts.monospace.name ];
            size = 16;
          };
          frame = "buttonless";
          title-hidden = true;
          tabs = false;
        };
      };
    };
}
