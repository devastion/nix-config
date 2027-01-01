{ den, ... }:
let
  chromePolicies = {
    PasswordManagerEnabled = false;
    AutofillAddressEnabled = false;
    AutofillCreditCardEnabled = false;
    MetricsReportingEnabled = false;
    UrlKeyedAnonymizedDataCollectionEnabled = false;
    SafeBrowsingExtendedReportingEnabled = false;
    DefaultNotificationsSetting = 2;
    BackgroundModeEnabled = false;
    GenAiDefaultSettings = 2;
  };
in
{
  apps.chrome = {
    includes = [
      (den.batteries.unfree [ "google-chrome" ])
    ];
    persist.home = [ ".config/google-chrome" ];
    backupExcludes.home = [
      ".config/google-chrome/*/Cache"
      ".config/google-chrome/*/Code Cache"
      ".config/google-chrome/*/GPUCache"
      ".config/google-chrome/*/GrShaderCache"
      ".config/google-chrome/*/GraphiteDawnCache"
      ".config/google-chrome/*/ShaderCache"
      ".config/google-chrome/*/Service Worker/CacheStorage"
      ".config/google-chrome/Crash Reports"
      ".config/google-chrome/ComponentCrxCache"
    ];

    homebrewCasks = [
      {
        name = "google-chrome";
        args.require_sha = false;
      }
    ];
    darwin.system.defaults.CustomUserPreferences."com.google.Chrome" = chromePolicies;
    nixos =
      { pkgs, ... }:
      {
        stylix.targets.chromium.enable = true;
        environment.systemPackages = [ pkgs.google-chrome ];
        programs.chromium = {
          enable = true;
          extraOpts = chromePolicies;
        };
      };
  };
}
