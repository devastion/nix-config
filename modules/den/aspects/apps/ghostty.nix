{
  apps.ghostty = {
    homebrewCasks = [
      {
        name = "ghostty";
        greedy = true;
      }
    ];
    homeManager =
      {
        lib,
        pkgs,
        user,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
        mod = if isDarwin then "cmd" else "ctrl+shift";
        secondaryMod = if isDarwin then "${mod}+shift" else "${mod}+alt";
        digits = map toString (lib.range 1 9);
        keyTable = name: binds: [ "${name}/" ] ++ map (bind: "${name}/${bind}") binds;
      in
      {
        stylix.targets.ghostty = {
          enable = true;
          colors.enable = false;
        };
        programs.ghostty = {
          enable = true;
          systemd.enable = false;
          package = if isDarwin then null else pkgs.ghostty;
          clearDefaultKeybinds = true;
          settings = {
            theme = "${pkgs.vimPlugins.tokyonight-nvim}/extras/ghostty/${user.theme}";
            font-style = "Regular";
            font-style-italic = "Regular";
            font-style-bold-italic = "Bold";
            font-feature = [
              "cv01"
              "cv04"
            ];
            alpha-blending = "linear-corrected";
            bold-color = "bright";
            cursor-style = "block";
            cursor-style-blink = false;

            window-padding-x = 8;
            window-padding-y = 8;
            window-padding-balance = true;
            window-decoration = if isDarwin then "auto" else "none";
            window-step-resize = true;
            window-inherit-working-directory = false;
            resize-overlay = "after-first";
            quit-after-last-window-closed = true;
            confirm-close-surface = false;

            working-directory = "home";
            scrollback-limit-lines = 100000;
            scrollback-limit-bytes = 250000000;
            mouse-hide-while-typing = true;
            right-click-action = "context-menu";
            notify-on-command-finish = "unfocused";
            notify-on-command-finish-action = "no-bell,notify";
            bell-features = "no-attention";

            shell-integration = "detect";
            shell-integration-features = "no-cursor, sudo, title, ssh-env, ssh-terminfo, path";

            clipboard-read = "ask";
            clipboard-write = "allow";
            clipboard-trim-trailing-spaces = true;
            clipboard-paste-protection = true;
            clipboard-paste-bracketed-safe = true;
            copy-on-select = "clipboard";

            keybind = [
              "performable:${mod}+c=copy_to_clipboard"
              "performable:${mod}+v=paste_from_clipboard"
              "${mod}+a=select_all"
              "${mod}+r=reload_config"
              "${mod}+g=navigate_search:next"
              "${secondaryMod}+g=navigate_search:previous"
              "performable:escape=end_search"
              "${mod}+plus=increase_font_size:1"
              "${mod}+equal=increase_font_size:1"
              "${mod}+minus=decrease_font_size:1"
              "${mod}+zero=reset_font_size"
              "${mod}+n=new_window"
              "${mod}+q=quit"

              "ctrl+h=text:\\x08"
              "ctrl+j=text:\\x0a"
              "ctrl+k=text:\\x0b"
              "ctrl+l=text:\\x0c"
              "${mod}+home=text:\\x00\\x1b[H"
              "${mod}+end=text:\\x00\\x1b[F"
              "${mod}+arrow_up=text:\\x00\\x10"
              "${mod}+arrow_down=text:\\x00\\x0e"
              "${secondaryMod}+j=write_scrollback_file:open"

              "${mod}+t=text:\\x00\\x63"
              "${mod}+w=text:\\x00\\x78"
              "${mod}+d=text:\\x00\\x7C"
              "${secondaryMod}+d=text:\\x00\\x2D"
              "${secondaryMod}+left_bracket=text:\\x00\\x4e"
              "${secondaryMod}+right_bracket=text:\\x00\\x6e"
              "${mod}+p=text:\\x00\\x20"
              "${mod}+o=text:\\x00\\x46"
              "${mod}+b=text:\\x00\\x62"
              "${mod}+f=text:\\x00\\x2f"
              "${mod}+k=text:\\x00\\x0c"
              "${secondaryMod}+w=text:\\x00\\x26"
              "${secondaryMod}+enter=text:\\x00\\x7a"
              "${mod}+alt+equal=text:\\x00\\x45"
              "${mod}+alt+arrow_left=text:\\x00\\x1b[D"
              "${mod}+alt+arrow_right=text:\\x00\\x1b[C"
              "${mod}+alt+arrow_up=text:\\x00\\x1b[A"
              "${mod}+alt+arrow_down=text:\\x00\\x1b[B"
              "alt+v=text:\\x00\\x0d"

              "alt+t=activate_key_table:ghostty"
            ]
            ++ keyTable "ghostty" (
              [
                "alt+t=deactivate_key_table"
                "alt+v=activate_key_table:vim"
                "shift+page_up=scroll_page_up"
                "shift+page_down=scroll_page_down"
                "${mod}+home=scroll_to_top"
                "${mod}+end=scroll_to_bottom"
                "${mod}+arrow_up=jump_to_prompt:-1"
                "${mod}+arrow_down=jump_to_prompt:1"
                "${mod}+p=toggle_command_palette"
                "${mod}+k=clear_screen"
                "${mod}+f=start_search"
                "${mod}+t=new_tab"
                "${mod}+w=close_surface"
                "${secondaryMod}+w=close_tab:this"
                "${secondaryMod}+[=previous_tab"
                "${secondaryMod}+]=next_tab"
                "${mod}+d=new_split:right"
                "${secondaryMod}+d=new_split:down"
                "${mod}+alt+arrow_left=goto_split:left"
                "${mod}+alt+arrow_right=goto_split:right"
                "${mod}+alt+arrow_up=goto_split:up"
                "${mod}+alt+arrow_down=goto_split:down"
                "${secondaryMod}+enter=toggle_split_zoom"
                "${mod}+alt+equal=equalize_splits"
              ]
              ++ map (n: "${mod}+${n}=goto_tab:${n}") digits
            )
            ++ keyTable "vim" [
              "j=scroll_page_lines:1"
              "k=scroll_page_lines:-1"
              "ctrl+d=scroll_page_down"
              "ctrl+u=scroll_page_up"
              "ctrl+f=scroll_page_down"
              "ctrl+b=scroll_page_up"
              "shift+j=scroll_page_down"
              "shift+k=scroll_page_up"
              "g>g=scroll_to_top"
              "shift+g=scroll_to_bottom"
              "slash=start_search"
              "n=navigate_search:next"
              "shift+n=navigate_search:previous"
              "y=copy_to_clipboard:mixed"
              "shift+semicolon=toggle_command_palette"
              "escape=deactivate_key_table"
              "q=deactivate_key_table"
              "i=deactivate_key_table"
              "alt+v=deactivate_key_table"
              "catch_all=ignore"
            ]
            ++ map (n: "${mod}+${n}=text:\\x00\\x3${n}") digits
            ++ lib.optionals isDarwin [
              "cmd+enter=toggle_fullscreen"
              "cmd+arrow_left=text:\\x01"
              "cmd+arrow_right=text:\\x05"
              "cmd+backspace=text:\\x15"
              "global:ctrl+alt+cmd+grave_accent=toggle_quick_terminal"
            ];
          }
          // lib.optionalAttrs isDarwin {
            macos-titlebar-style = "hidden";
            macos-window-buttons = "hidden";
            macos-titlebar-proxy-icon = "hidden";
            macos-window-shadow = false;
            macos-option-as-alt = "left";
            macos-dock-drop-behavior = "new-window";
            macos-hidden = "never";
            font-thicken = true;
            font-thicken-strength = 1;

            quick-terminal-position = "center";
            quick-terminal-screen = "macos-menu-bar";
            quick-terminal-autohide = false;
            quick-terminal-animation-duration = 0;

            auto-update = "off";
          }
          // lib.optionalAttrs isLinux {
            gtk-single-instance = true;
          };
        };
      };
  };
}
