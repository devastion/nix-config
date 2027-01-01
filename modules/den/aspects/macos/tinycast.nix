{
  macos.tinycast = {
    homebrewCasks = [
      {
        name = "tinycast";
        greedy = true;
      }
    ];
    homeManager =
      { lib, ... }:
      {
        xdg.configFile."tinycast/settings.json".text = lib.toJSON (
          {
            general = {
              launcherShortcut = "cmd+space";
              showInMenuBar = false;
              automaticallyCheckForUpdates = false;
              popToRootSeconds = 0;
              escapeKeyBehavior = "navigateBackOrClose";
              autoSwitchInputSource = "com.apple.keylayout.US";
              language = "en";
              supportReminders = false;
            };
            appearance = {
              theme = "dark";
              animations = false;
              compactMode = false;
              interfaceSize = "standard";
              followCursorAcrossDisplays = false;
              dragToReposition = false;
            };
            clipboard = {
              enabled = true;
              retentionDays = 7;
              defaultAction = "paste";
              disabledApps = [
                "com.apple.keychainaccess"
                "com.apple.Passwords"
                "com.bitwarden.desktop"
                "md.obsidian"
              ];
            };
            applications = {
              enabled = true;
              searchScopes = [
                "/Applications"
                "/System/Applications"
                "/System/Applications/Utilities"
                "/System/Library/CoreServices/Applications"
                "/System/Volumes/Preboot/Cryptexes/App/System/Applications"
                "/System/Library/CoreServices/Finder.app"
                "~/Applications"
              ];
            };
            calculator.numberStyle = "english";
            search.sensitivity = "high";
            systemActions.actions =
              lib.genAttrs
                [
                  "restart"
                  "shut-down"
                  "log-out"
                  "quit-all-apps"
                  "empty-trash"
                  "toggle-stage-manager"
                  "volume-0"
                  "volume-25"
                  "volume-50"
                  "volume-75"
                  "volume-100"
                ]
                (_: {
                  showInLauncher = false;
                });
          }
          // lib.genAttrs [ "ai" "fileSearch" "notes" "navigation" "windowManagement" ] (_: {
            enabled = false;
          })
        );
      };
  };
}
