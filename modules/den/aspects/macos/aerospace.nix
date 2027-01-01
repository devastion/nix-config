{ lib, ... }:
let
  mod = "ctrl-alt-cmd";

  apps = {
    chrome = "com.google.Chrome";
    firefox = "org.mozilla.firefox";
    mail = "com.apple.mail";
    safari = "com.apple.Safari";
  };

  workspaces = [
    {
      id = "1";
      name = "browser";
      monitor = "main";
      layout = "h_tiles";
    }
    {
      id = "2";
      name = "apps";
      monitor = "main";
    }
    {
      id = "3";
      name = "editor";
      monitor = "main";
    }
    {
      id = "4";
      name = "media";
      monitor = "main";
    }
    {
      id = "5";
      name = "mail";
      monitor = "main";
    }
    {
      id = "6";
      name = "terminal";
      monitor = "secondary";
      layout = "h_tiles";
    }
    {
      id = "7";
      name = "calls";
      monitor = "main";
    }
    {
      id = "8";
      name = "productivity";
      monitor = "main";
      layout = "h_tiles";
    }
  ];
  workspacesByName = lib.listToAttrs (
    map (workspace: lib.nameValuePair workspace.name workspace) workspaces
  );
  workspaceBindings = lib.listToAttrs (
    lib.concatMap (workspace: [
      (lib.nameValuePair "${mod}-${workspace.id}" "workspace ${workspace.id}")
      (lib.nameValuePair "${mod}-shift-${workspace.id}" "move-node-to-workspace ${workspace.id} --focus-follows-window")
    ]) workspaces
  );

  placements = [
    {
      workspace = "browser";
      appIds = [
        apps.firefox
        apps.safari
      ];
    }
    {
      workspace = "browser";
      appIds = [ apps.chrome ];
      afterMove = [ "move --boundaries-action stop left" ];
    }
    {
      workspace = "apps";
      appIds = [
        "md.obsidian"
        "com.openai.codex"
        "com.anthropic.claudefordesktop"
        "com.earendil.pi-roam"
      ];
    }
    {
      workspace = "editor";
      appIds = [
        "com.google.antigravity"
        "com.google.antigravity-ide"
      ];
    }
    {
      workspace = "editor";
      appIds = [ "com.neovide.neovide" ];
      afterMove = [ "layout tiling" ];
    }
    {
      workspace = "media";
      appIds = [
        "com.spotify.client"
        "com.apple.Music"
        "com.apple.podcasts"
        "com.apple.Photos"
        "com.apple.TV"
        "com.apple.QuickTimePlayerX"
      ];
    }
    {
      workspace = "mail";
      appIds = [
        "com.apple.iCal"
        apps.mail
        "com.apple.MobileSMS"
        "com.apple.reminders"
      ];
    }
    {
      workspace = "terminal";
      appIds = [ "com.mitchellh.ghostty" ];
      afterMove = [ "layout tiling" ];
    }
    {
      workspace = "calls";
      appIds = [ "com.apple.FaceTime" ];
    }
    {
      workspace = "productivity";
      appIds = [ "com.apple.Notes" ];
    }
  ];
  placementRules = lib.concatMap (
    {
      workspace,
      appIds,
      afterMove ? [ ],
    }:
    let
      target = workspacesByName.${workspace};
    in
    map (app-id: {
      "if" = { inherit app-id; };
      run = [
        "move-node-to-workspace ${target.id}"
      ]
      ++ lib.optional (target ? layout) "layout --root --workspace ${target.id} ${target.layout}"
      ++ afterMove;
    }) appIds
  ) placements;

  float = app-id: title: {
    "if" = {
      inherit app-id;
      window-title-regex-substring = title;
    };
    run = "layout floating";
  };
  floatRules = [
    (float apps.safari "Bitwarden")
    (float apps.firefox "Bitwarden")
    (float apps.chrome "^(?!.*Google Chrome$)")
    (float apps.mail "^(?!.*[–—])")
  ];

  argb = hex: "0xff${hex}";

  gap = [
    { monitor."built-in" = 8; }
    12
  ];

  settings = {
    config-version = 2;
    enable-normalization-flatten-containers = false;
    enable-normalization-opposite-orientation-for-nested-containers = false;
    accordion-padding = 0;
    default-root-container-layout = "accordion";
    default-root-container-orientation = "vertical";
    automatically-unhide-macos-hidden-apps = true;
    on-focus-changed = [ "move-mouse window-lazy-center || move-mouse monitor-lazy-center" ];
    on-focused-monitor-changed = [ "move-mouse monitor-lazy-center" ];
    persistent-workspaces = map (workspace: workspace.id) workspaces;
    workspace-to-monitor-force-assignment = lib.listToAttrs (
      map (workspace: lib.nameValuePair workspace.id workspace.monitor) workspaces
    );
    gaps = {
      inner = {
        horizontal = gap;
        vertical = gap;
      };
      outer = {
        left = gap;
        bottom = gap;
        top = gap;
        right = gap;
      };
    };
    mode.main.binding = workspaceBindings // {
      cmd-h = [ ];
      cmd-alt-h = [ ];
      cmd-m = [ ];
      cmd-q = "close --quit-if-last-window";
      "${mod}-backspace" = "close-all-windows-but-current --quit-if-last-window";
      "${mod}-r" = "flatten-workspace-tree";
      "${mod}-t" = "layout h_tiles v_tiles";
      "${mod}-s" = "layout v_accordion";
      "${mod}-f" = "layout floating tiling";
      "${mod}-shift-f" = "fullscreen";
      "${mod}-h" = "focus left";
      "${mod}-j" = "focus down";
      "${mod}-k" = "focus up";
      "${mod}-l" = "focus right";
      "${mod}-shift-h" = "move left";
      "${mod}-shift-j" = "move down";
      "${mod}-shift-k" = "move up";
      "${mod}-shift-l" = "move right";
      "${mod}-shift-left" = "resize smart -50";
      "${mod}-shift-down" = "resize smart -50";
      "${mod}-shift-up" = "resize smart +50";
      "${mod}-shift-right" = "resize smart +50";
      alt-tab = "focus-back-and-forth || workspace-back-and-forth";
      alt-backtick = "workspace-back-and-forth";
      "${mod}-n" = "workspace next --wrap-around";
      "${mod}-p" = "workspace prev --wrap-around";
      "${mod}-shift-n" = "move-node-to-workspace next --wrap-around --focus-follows-window";
      "${mod}-shift-p" = "move-node-to-workspace prev --wrap-around --focus-follows-window";
      "${mod}-m" = "focus-monitor next --wrap-around";
      "${mod}-shift-m" = "move-node-to-monitor next --wrap-around --focus-follows-window";
      "${mod}-minus" = "volume down";
      "${mod}-equal" = "volume up";
      "${mod}-0" = "volume mute-toggle";
      "${mod}-space" = "mode service";
    };
    mode.service.binding =
      let
        leave = [ "mode main" ];
        rerunRules = [ "run-callback on-window-detected --for-every-window" ] ++ leave;
      in
      {
        esc = leave;
        "${mod}-space" = rerunRules;
        shift-r = rerunRules;
        r = [ "flatten-workspace-tree" ] ++ leave;
        a = [ "run-callback on-window-detected" ] ++ leave;
        c = "reload-config --dry-run";
        shift-c = "reload-config";
        shift-f = "fullscreen --no-outer-gaps";
        shift-h = "swap left";
        shift-j = "swap down";
        shift-k = "swap up";
        shift-l = "swap right";
        s = "split horizontal";
        v = "split vertical";
        t = "layout h_accordion";
        f = [ "layout floating tiling" ] ++ leave;
        backspace = [
          "close-all-windows-but-current --quit-if-last-window"
        ]
        ++ leave;
        h = "resize width -50";
        j = "resize height -50";
        k = "resize height +50";
        l = "resize width +50";
        "0" = "balance-sizes";
        "${mod}-h" = "join-with left";
        "${mod}-j" = "join-with down";
        "${mod}-k" = "join-with up";
        "${mod}-l" = "join-with right";
      };
    on-window-detected =
      floatRules
      ++ placementRules
      ++ [
        {
          "if" = "true";
          run = "layout floating";
        }
      ];
  };
in
{
  macos.aerospace = {

    homeManager =
      { config, ... }:
      let
        inherit (config.lib.stylix) colors;
        aerospace = lib.getExe config.programs.aerospace.package;
        borders = lib.getExe config.services.jankyborders.package;
        active = argb colors.base0D;
      in
      {
        programs.aerospace = {
          enable = true;
          launchd.enable = true;
          settings = settings // {
            on-mode-changed = ''exec-and-forget ${borders} active_color=$([ "$(${aerospace} list-modes --current)" = main ] && echo ${active} || echo ${argb colors.base08})'';
          };
        };
        services.jankyborders = {
          enable = true;
          settings = {
            active_color = active;
            hidpi = "on";
            inactive_color = argb colors.base02;
            order = "above";
            style = "uniform";
            width = 8.0;
            blacklist = lib.escapeShellArg (
              lib.concatStringsSep "," [
                "Spotlight"
                "System Settings"
                "QuickLookUIService"
              ]
            );
          };
        };
      };
  };
}
