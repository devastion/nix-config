{ lib, ... }:
{
  shell.utilities = {
    backupExcludes.home = [ ".local/state/sqlite_history*" ];
    provides.to-hosts.darwin.homebrew.brews = [ "terminal-notifier" ];

    homeManager =
      {
        config,
        osConfig,
        pkgs,
        self',
        ...
      }:
      let
        inherit (config.lib.stylix) colors;
        base16 = colors.withHashtag;
        log = "${config.xdg.stateHome}/tealdeer/update.log";
        rgb = base: {
          rgb = lib.genAttrs [ "r" "g" "b" ] (channel: lib.toInt colors."${base}-rgb-${channel}");
        };
      in
      {
        home = {
          packages = [
            self'.packages.clipboard
            (self'.packages.notify.override {
              notifierPath = "${osConfig.homebrew.prefix}/bin/terminal-notifier";
            })
            pkgs.curl
            pkgs.dust
            pkgs.hyperfine
            pkgs.imagemagick
            pkgs.jless
            pkgs.procs
            pkgs.sqlite
            pkgs.trash-cli
          ];
          shellAliases = {
            bench-warm = "hyperfine --warmup 3";
            curl-fetch = ''curl --disable --config "$CURL_HOME/fetch.conf"'';
            del = "command rm";
            dust-local = "dust --limit-filesystem";
            jless = "jless --relative-line-numbers --scrolloff 8";
            rm = "trash -v";
          };
          sessionVariables = {
            CURL_HOME = "${config.xdg.configHome}/curl";
            SQLITE_HISTORY = "${config.xdg.stateHome}/sqlite_history";
          };
        };

        xdg = {
          configFile."curl/fetch.conf".text = ''
            compressed
            location
            progress-bar
            retry-connrefused
            show-error
            tlsv1.2
            http2
            connect-timeout = 10
            proto-default = "https"
            proto-redir = "=https"
            retry = 3
            retry-delay = 1
            retry-max-time = 60
          '';
          stateFile."tealdeer/.keep".text = "";
        };

        launchd.agents.tldr-update.config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
          StandardOutPath = log;
          StandardErrorPath = log;
        };

        stylix.targets.bottom.enable = true;

        programs = {
          bottom = {
            enable = true;
            settings = {
              flags = {
                temperature_type = "c";
                enable_cache_memory = true;
                show_table_scroll_position = true;
                group_processes = true;
                process_memory_as_value = true;
                tree = true;
              };
              styles.widgets = {
                selected_text.bg_color = lib.mkForce base16.base02;
                disabled_text.color = lib.mkForce base16.base03;
              };
            };
          };
          lesspipe.enable = true;
          tealdeer = {
            enable = true;
            settings = {
              directories.cache_dir = "${config.xdg.cacheHome}/tealdeer";
              style = {
                description.foreground = rgb "base05";
                command_name = {
                  foreground = rgb "base0C";
                  bold = true;
                };
                example_text.foreground = rgb "base0B";
                example_code.foreground = rgb "base0D";
                example_variable = {
                  foreground = rgb "base0A";
                  underline = true;
                };
              };
            };
          };
        };
      };
  };
}
