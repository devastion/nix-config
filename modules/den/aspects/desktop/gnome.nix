{
  desktop.gnome = {
    persist = {
      directories = [ "/var/lib/AccountsService" ];
      home = [
        "Desktop"
        "Documents"
        "Downloads"
        "Music"
        "Pictures"
        "Videos"
        ".config/dconf"
        {
          directory = ".local/share/keyrings";
          mode = "0700";
        }
        ".local/state/wireplumber"
      ];
    };

    nixos =
      { lib, pkgs, ... }:
      {
        stylix.targets = {
          gnome.enable = true;
          gtk.enable = true;
          gtksourceview.enable = true;
        };
        environment = {
          gnome.excludePackages = [ pkgs.gnome-console ];
          sessionVariables.NIXOS_OZONE_WL = "1";
          systemPackages = [ pkgs.wl-clipboard ];
        };
        programs.dconf.profiles.user.databases = [
          {
            settings = {
              "org/gnome/desktop/input-sources".sources = [
                (lib.gvariant.mkTuple [
                  "xkb"
                  "us"
                ])
                (lib.gvariant.mkTuple [
                  "xkb"
                  "bg+phonetic"
                ])
              ];
              "org/gnome/settings-daemon/plugins/power".sleep-inactive-ac-type = "nothing";
              "org/gnome/desktop/screensaver" = {
                lock-enabled = true;
                lock-delay = lib.gvariant.mkUint32 0;
              };
              "org/gnome/desktop/notifications".show-in-lock-screen = false;
              "org/gnome/desktop/privacy" = {
                report-technical-problems = false;
                send-software-usage-stats = false;
                remove-old-temp-files = true;
                remove-old-trash-files = true;
              };
              "org/gnome/system/location".enabled = false;
            };
          }
        ];
        xdg.sounds.enable = true;
        services = {
          avahi.enable = false;
          desktopManager.gnome.enable = true;
          displayManager = {
            defaultSession = "gnome";
            gdm = {
              enable = true;
              autoSuspend = false;
            };
          };
          gnome = {
            core-developer-tools.enable = false;
            games.enable = false;
            gcr-ssh-agent.enable = false;
            gnome-initial-setup.enable = false;
            gnome-remote-desktop.enable = false;
            gnome-user-share.enable = false;
            localsearch.enable = false;
            rygel.enable = false;
            tinysparql.enable = false;
          };
          pipewire = {
            enable = true;
            alsa.enable = true;
            pulse.enable = true;
          };
          printing.enable = false;
        };
      };

    homeManager =
      {
        config,
        lib,
        user,
        ...
      }:
      let
        keys = "org/gnome/settings-daemon/plugins/media-keys";
        terminal = "${keys}/custom-keybindings/ghostty";
      in
      {
        stylix.targets = {
          gnome.enable = true;
          gnome-text-editor.enable = true;
          gtk.enable = true;
          gtksourceview.enable = true;
        };
        dconf.settings = {
          "org/gnome/desktop/interface" = {
            enable-hot-corners = false;
            show-battery-percentage = true;
          };
          "org/gnome/desktop/peripherals/touchpad" = {
            tap-to-click = true;
            natural-scroll = true;
          };
          "org/gnome/desktop/wm/keybindings" = {
            switch-to-workspace-left = [
              "<Super>Page_Up"
              "<Super>KP_Prior"
              "<Super><Alt>Left"
              "<Control><Alt>Left"
              "<Super><Alt>h"
            ];
            switch-to-workspace-right = [
              "<Super>Page_Down"
              "<Super>KP_Next"
              "<Super><Alt>Right"
              "<Control><Alt>Right"
              "<Super><Alt>l"
            ];
            cycle-windows = [
              "<Alt>Escape"
              "<Super><Alt>j"
            ];
            cycle-windows-backward = [
              "<Shift><Alt>Escape"
              "<Super><Alt>k"
            ];
          };
        }
        // lib.optionalAttrs user.viMode {
          "org/gnome/TextEditor".keybindings = "vim";
        }
        // lib.optionalAttrs config.programs.ghostty.enable {
          "${keys}".custom-keybindings = [ "/${terminal}/" ];
          "${terminal}" = {
            name = "Ghostty";
            command = lib.getExe config.programs.ghostty.package;
            binding = "<Control><Alt>t";
          };
        };
      };
  };
}
