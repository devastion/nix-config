{
  macos.karabiner = {
    homebrewCasks = [
      {
        name = "karabiner-elements";
        args.appdir = "/Applications";
      }
    ];
    homeManager =
      {
        lib,
        pkgs,
        ...
      }:
      let
        external = {
          vendor_id = 9494;
          product_id = 32;
        };
        mouse = {
          vendor_id = 1133;
          product_id = 50475;
        };

        key = key_code: { inherit key_code; };
        input = code: (key code) // { modifiers.optional = [ "any" ]; };
        chord = modifier: key_code: {
          inherit key_code;
          modifiers = {
            mandatory = [ modifier ];
            optional = [ "any" ];
          };
        };
        remap = from: to: {
          inherit from;
          to = [ to ];
        };
        swap = a: b: [
          (remap (input a) (key b))
          (remap (input b) (key a))
        ];
        modifiedKey = modifier: key_code: {
          inherit key_code;
          modifiers = [ modifier ];
        };
        functionKey =
          n:
          let
            code = "f${toString n}";
          in
          [
            (remap (chord "fn" code) (key code))
            (remap (input code) (modifiedKey "fn" code))
          ];

        ruleWith = attrs: description: mappings: {
          inherit description;
          manipulators = map (mapping: { type = "basic"; } // attrs // mapping) mappings;
        };
        rule = ruleWith { };
        onDevice =
          device:
          ruleWith {
            conditions = [
              {
                type = "device_if";
                identifiers = [ device ];
              }
            ];
          };
        externalRule = onDevice external;
        navigationRule = ruleWith {
          conditions = [
            {
              type = "frontmost_application_unless";
              bundle_identifiers = [
                "^com\\.apple\\.Terminal$"
                "^com\\.googlecode\\.iterm2$"
                "^com\\.mitchellh\\.ghostty$"
                "^com\\.microsoft\\.rdc\\."
                "^com\\.apple\\.ScreenSharing$"
                "^com\\.parallels\\."
                "^com\\.vmware\\.fusion$"
              ];
            }
          ];
        };

        launchers =
          lib.mapAttrs (_: id: "/usr/bin/open -b ${id}") {
            a = "com.apple.ActivityMonitor";
            b = "org.mozilla.firefox";
            c = "com.apple.iCal";
            e = "com.apple.finder";
            i = "com.apple.systempreferences";
            o = "md.obsidian";
          }
          // {
            g = ''/usr/bin/open -b com.mitchellh.ghostty "$HOME"'';
            v = "/usr/bin/open -g tinycast://command/clipboard-history";
            slash = "/usr/bin/open -b com.neovide.neovide ${pkgs.writeText "shortcuts.txt" ''
              Hyper (hold Caps Lock)
              A Activity Monitor   B Firefox   C Calendar   E Finder
              G New Ghostty   Grave Quick Ghostty   I System Settings
              O Obsidian   V Clipboard
              F Float/tile
              H/J/K/L Focus   Space Service mode   Slash Shortcut guide
              Shift+H/J/K/L Move window

              Right Command
              H/J/K/L Arrows   U/D Page up/down   B/W Previous/next word
              A/E Line start/end   G/Shift+G Document start/end
              X Forward delete   Backspace Delete word
            ''}";
          };

        rules = [
          (rule "Caps Lock: Escape when tapped, Hyper (Cmd+Ctrl+Alt) when held" [
            {
              from = input "caps_lock";
              to = [
                {
                  key_code = "left_command";
                  modifiers = [
                    "left_control"
                    "left_option"
                  ];
                }
              ];
              to_if_alone = [ (key "escape") ];
            }
          ])
          (rule "Escape: Escape when tapped, Caps Lock when held" [
            {
              from = input "escape";
              to_if_alone = [ (key "escape") ];
              to_if_held_down = [ (key "caps_lock") ];
            }
          ])
          (rule "Hyper: application shortcuts" (
            lib.mapAttrsToList (
              key_code: shell_command:
              remap
                {
                  inherit key_code;
                  modifiers.mandatory = [
                    "command"
                    "control"
                    "option"
                  ];
                }
                {
                  inherit shell_command;
                  repeat = false;
                }
            ) launchers
          ))
          (navigationRule "Right Command: text navigation" (
            [
              (remap {
                key_code = "g";
                modifiers.mandatory = [
                  "right_command"
                  "shift"
                ];
              } (modifiedKey "command" "down_arrow"))
            ]
            ++ lib.mapAttrsToList (letter: action: remap (chord "right_command" letter) action) {
              u = key "page_up";
              d = key "page_down";
              b = modifiedKey "option" "left_arrow";
              w = modifiedKey "option" "right_arrow";
              a = modifiedKey "command" "left_arrow";
              e = modifiedKey "command" "right_arrow";
              g = modifiedKey "command" "up_arrow";
              x = key "delete_forward";
              delete_or_backspace = modifiedKey "option" "delete_or_backspace";
            }
          ))
          (navigationRule "Right Command + hjkl: arrow keys" (
            lib.mapAttrsToList
              (letter: direction: remap (chord "right_command" letter) (key "${direction}_arrow"))
              {
                h = "left";
                j = "down";
                k = "up";
                l = "right";
              }
          ))
          (externalRule "External keyboard: swap Command and Option" (
            swap "left_command" "left_option" ++ swap "right_command" "right_option"
          ))
          (externalRule "External keyboard: F1-F12 as standard function keys" (
            lib.concatMap functionKey (lib.range 1 12)
          ))
          (onDevice mouse "Mouse side buttons: volume; Shift for back/forward" [
            (remap {
              pointing_button = "button4";
              modifiers.mandatory = [ "shift" ];
            } (modifiedKey "command" "open_bracket"))
            (remap {
              pointing_button = "button5";
              modifiers.mandatory = [ "shift" ];
            } (modifiedKey "command" "close_bracket"))
            (remap { pointing_button = "button4"; } {
              consumer_key_code = "volume_decrement";
            })
            (remap { pointing_button = "button5"; } {
              consumer_key_code = "volume_increment";
            })
          ])
        ];

        profile = {
          name = "Default profile";
          selected = true;
          virtual_hid_keyboard.keyboard_type_v2 = "ansi";
          complex_modifications = {
            inherit rules;
            parameters = {
              "basic.to_if_alone_timeout_milliseconds" = 200;
              "basic.to_if_held_down_threshold_milliseconds" = 250;
              "basic.simultaneous_threshold_milliseconds" = 50;
            };
          };
          devices = [
            {
              identifiers = mouse // {
                is_pointing_device = true;
              };
              ignore_vendor_events = true;
              ignore = false;
              mouse_flip_vertical_wheel = true;
            }
            {
              identifiers = mouse // {
                is_keyboard = true;
              };
              ignore_vendor_events = true;
            }
            {
              identifiers = external // {
                is_keyboard = true;
              };
              ignore_vendor_events = true;
              disable_built_in_keyboard_if_exists = true;
            }
          ];
        };
        settings = {
          global = {
            enable_notification_window = false;
            show_in_menu_bar = false;
          };
          profiles = [ profile ];
        };
      in
      {
        xdg.configFile."karabiner/karabiner.json" = {
          text = lib.toJSON settings;
          onChange = ''
            service=$(/bin/launchctl print "gui/$UID" 2> /dev/null \
              | /usr/bin/awk '$1 ~ /^[0-9]+$/ && $3 ~ /Karabiner-Console-User-Server/ { print $3 }') || true
            [ -z "$service" ] || run /bin/launchctl kickstart -k "gui/$UID/$service" || true
          '';
        };
      };
  };
}
