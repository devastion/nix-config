{ lib, ... }:
let
  policies = {
    DisableTelemetry = true;
    DisableFirefoxStudies = true;
    DisablePocket = true;
    DontCheckDefaultBrowser = true;
    OfferToSaveLogins = false;
    PasswordManagerEnabled = false;
    AutofillAddressEnabled = false;
    AutofillCreditCardEnabled = false;
    HttpsOnlyMode = "enabled";
    NetworkPrediction = false;
    EnableTrackingProtection = {
      Value = true;
      Cryptomining = true;
      Fingerprinting = true;
      EmailTracking = true;
    };
    UserMessaging = {
      ExtensionRecommendations = false;
      FeatureRecommendations = false;
      UrlbarInterventions = false;
      SkipOnboarding = true;
      MoreFromMozilla = false;
      FirefoxLabs = false;
    };
    GenerativeAI = {
      Enabled = false;
      Chatbot = false;
      LinkPreviews = false;
      TabGroups = false;
    };
    FirefoxHome = {
      SponsoredTopSites = false;
      SponsoredPocket = false;
      SponsoredStories = false;
      Pocket = false;
      Stories = false;
    };
    ExtensionSettings = {
      "uBlock0@raymondhill.net" = {
        installation_mode = "force_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
        private_browsing = true;
      };
      "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = {
        installation_mode = "normal_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/vimium-ff/latest.xpi";
        private_browsing = false;
      };
    };
  };
in
{
  apps.firefox = {
    persist.home = [
      ".config/mozilla"
      ".mozilla"
    ];

    homebrewCasks = [ "firefox" ];

    nixos = {
      programs.firefox = {
        enable = true;
        inherit policies;
      };
      xdg.mime.defaultApplications = lib.genAttrs [
        "text/html"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ] (_: "firefox.desktop");
    };

    homeManager =
      {
        config,
        host,
        pkgs,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
        profile = host.name;
        nixEngine = name: alias: template: {
          inherit name;
          urls = [ { inherit template; } ];
          icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
          definedAliases = [ alias ];
        };
      in
      {
        programs.firefox = {
          enable = true;
          package = null;
          policies = lib.mkIf isDarwin policies;
          profiles.${profile} = {
            isDefault = true;
            settings = {
              "layout.css.prefers-color-scheme.content-override" = 0;
              "font.name.monospace.x-western" = config.stylix.fonts.monospace.name;
            }
            // lib.optionalAttrs isLinux {
              "gfx.webrender.all" = true;
              "media.av1.enabled" = false;
            };
            userChrome = with config.lib.stylix.colors.withHashtag; ''
              :root {
                --toolbar-bgcolor: ${base01} !important;
                --toolbar-color: ${base05} !important;
                --lwt-accent-color: ${base00} !important;
                --lwt-text-color: ${base05} !important;
                --tab-selected-bgcolor: ${base02} !important;
                --toolbar-field-background-color: ${base00} !important;
                --toolbar-field-color: ${base05} !important;
                --focus-outline-color: ${base0D} !important;
              }
            '';
            search = {
              force = true;
              default = "ddg";
              engines = {
                nix-packages =
                  nixEngine "Nix Packages" "@nix"
                    "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";
                nix-options =
                  nixEngine "NixOS Options" "@nixopt"
                    "https://search.nixos.org/options?channel=unstable&query={searchTerms}";
                home-manager =
                  nixEngine "Home Manager Options" "@hm"
                    "https://home-manager-options.extranix.com/?query={searchTerms}&release=master";
                bing.metaData.hidden = true;
                ebay.metaData.hidden = true;
              };
            };
            id = 0;
            path = "nix-systems-${profile}";
          };
        };
      };
  };
}
