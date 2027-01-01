{ lib, ... }:
let
  binding = keys: run: desc: {
    on = lib.stringToCharacters keys;
    inherit run desc;
  };
  fetchers =
    name:
    map
      (url: {
        inherit url;
        run = name;
        group = name;
      })
      [
        "*"
        "*/"
      ];
in
{
  shell.yazi = {
    persist.home = [ ".local/state/yazi" ];

    provides.to-hosts.darwin.homebrew.brews = [ "tag" ];

    homeManager =
      {
        config,
        host,
        osConfig,
        pkgs,
        user,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin;
        tokyonight = "${pkgs.vimPlugins.tokyonight-nvim}/extras";
        colors = config.lib.stylix.colors.withHashtag;
      in
      {
        xdg.configFile."yazi/theme.toml".source = pkgs.runCommandLocal "yazi-theme.toml" { } ''
          substitute ${tokyonight}/yazi/${user.theme}.toml theme.toml \
            --replace-fail '# syntect_theme = "path/to/tmTheme"' \
              'syntect_theme = "${tokyonight}/sublime/${user.theme}.tmTheme"' \
            --replace-fail '{ name = ' '{ url = '
          {
            sed '/^\[help\]/,/^\[filetype\]/{s/^on /chord /;s/^desc /action /}' theme.toml
            printf '\n[indicator]\n'
            sed -n '/^\[mgr\]/,/^\[tabs\]/{s/^hovered /current /p;s/^preview_hovered /preview /p}' theme.toml
          } > $out
        '';
        programs.yazi = {
          enable = true;

          extraPackages = [
            pkgs.ouch
          ]
          ++ lib.optionals isDarwin [
            (pkgs.writeShellScriptBin "tag" ''
              exec ${lib.escapeShellArg osConfig.homebrew.prefix}/bin/tag "$@"
            '')
          ];

          settings = {
            mgr = {
              sort_by = "natural";
              show_hidden = true;
              scrolloff = 8;
              linemode = "size";
            };
            plugin = {
              prepend_fetchers = fetchers "git" ++ lib.optionals isDarwin (fetchers "mactag");
              prepend_previewers = [
                {
                  mime = "application/{*zip,tar,bzip2,7z*,rar,xz,zstd,java-archive}";
                  run = "ouch";
                }
              ];
            };
          };

          plugins = {
            inherit (pkgs.yaziPlugins)
              chmod
              lazygit
              ouch
              compress
              diff
              jump-to-char
              smart-enter
              smart-filter
              toggle-pane
              vcs-files
              ;
            full-border = {
              package = pkgs.yaziPlugins.full-border;
              setup = true;
            };
            git = {
              package = pkgs.yaziPlugins.git;
              setup = true;
            };
          }
          // lib.optionalAttrs isDarwin {
            mactag = {
              package = pkgs.yaziPlugins.mactag;
              setup = true;
              settings = {
                keys = {
                  r = "Red";
                  o = "Orange";
                  y = "Yellow";
                  g = "Green";
                  b = "Blue";
                  p = "Purple";
                  a = "Gray";
                };
                colors = {
                  Red = colors.base08;
                  Orange = colors.base09;
                  Yellow = colors.base0A;
                  Green = colors.base0B;
                  Blue = colors.base0D;
                  Purple = colors.base0E;
                  Gray = colors.base04;
                };
              };
            };
          };

          keymap.mgr.prepend_keymap = [
            (binding "j" "arrow 1" "Move down")
            (binding "k" "arrow -1" "Move up")
            (binding "l" "plugin smart-enter" "Enter directory or open hovered file")
            (binding "M" "arrow 50vp" "Move to middle of viewport")
            (binding "f" "plugin jump-to-char" "Jump to character")
            (binding "F" "filter --smart" "Filter files")
            (binding "gF" "plugin smart-filter" "Filter and enter unique directory")
            (binding "T" "plugin toggle-pane min-preview" "Toggle preview")
            (binding "gP" "plugin toggle-pane max-preview" "Maximize or restore preview")
            (binding "gv" "plugin vcs-files" "Show Git changes")
            (binding "R" "rename --empty=stem --cursor=start" "Rename while preserving extension")
            (binding "cp" "plugin diff" "Copy diff of selected and hovered files")
            (binding "C" "plugin compress" "Archive selected files")
            (binding "cm" "plugin chmod" "Chmod selected files")
            (binding "gl" "plugin lazygit" "Open lazygit")
          ]
          ++ lib.optional (user.repositoriesDir != null) (
            binding "gr" "cd ~/${user.repositoriesDir}" "Go to repositories"
          )
          ++ lib.optional (host.checkout != null) (
            binding "gn" "cd ${lib.escapeShellArg host.checkout}" "Go to Nix configuration"
          )
          ++ lib.optionals isDarwin [
            (binding "ba" "plugin mactag add" "Add Finder tag")
            (binding "br" "plugin mactag remove" "Remove Finder tag")
          ];
        };
      };
  };
}
