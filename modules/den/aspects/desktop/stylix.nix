{ inputs, ... }:
let
  terminalFontSize = 16;
in
{
  flake-file.inputs.stylix.url = "github:nix-community/stylix";

  desktop.stylix = {
    os =
      {
        config,
        pkgs,
        self',
        ...
      }:
      {
        stylix = {
          enable = true;
          autoEnable = false;
          base16Scheme = {
            scheme = "Tokyo Night";
            base00 = "1a1b26";
            base01 = "292e42";
            base02 = "283457";
            base03 = "565f89";
            base04 = "737aa2";
            base05 = "c0caf5";
            base06 = "c0caf5";
            base07 = "c0caf5";
            base08 = "f7768e";
            base09 = "ff9e64";
            base0A = "e0af68";
            base0B = "9ece6a";
            base0C = "7dcfff";
            base0D = "7aa2f7";
            base0E = "bb9af7";
            base0F = "db4b4b";
          };
          polarity = "dark";
          fonts = {
            monospace = {
              package = pkgs.maple-mono.Normal-NF;
              name = "Maple Mono Normal NF";
            };
            sansSerif = {
              package = self'.packages.sf-pro;
              name = "SF Pro";
            };
            serif = config.stylix.fonts.sansSerif;
            emoji.name = "Apple Color Emoji";
          };
          targets.font-packages.enable = true;
        };
      };

    darwin =
      { pkgs, ... }:
      {
        imports = [ inputs.stylix.darwinModules.stylix ];
        stylix.fonts = {
          emoji.package = pkgs.emptyDirectory;
          sizes.terminal = terminalFontSize * 3.0 / 4;
        };
      };

    nixos =
      { self', ... }:
      {
        imports = [ inputs.stylix.nixosModules.stylix ];
        stylix = {
          overlays.enable = true;
          fonts = {
            emoji.package = self'.packages.apple-color-emoji;
            sizes.terminal = terminalFontSize;
          };
          targets = {
            console.enable = true;
            fontconfig.enable = true;
            nixos-icons.enable = true;
          };
        };
      };
  };
}
