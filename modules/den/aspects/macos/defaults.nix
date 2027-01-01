{ inputs, ... }:
{
  flake-file.inputs.nix-plist-manager.url = "github:sushydev/nix-plist-manager";

  macos.defaults = {
    darwin =
      { config, ... }:
      let
        user = config.home-manager.users.${config.system.primaryUser};
        inherit (config.homebrew.caskArgs) appdir;
        screenshots = "${user.xdg.userDirs.pictures}/Screenshots";
      in
      {
        imports = [ inputs.nix-plist-manager.darwinModules.default ];

        environment.variables.COPYFILE_DISABLE = "1";

        networking.applicationFirewall = {
          enable = true;
          enableStealthMode = true;
          blockAllIncoming = false;
          allowSigned = false;
          allowSignedApp = false;
        };

        services.openssh.enable = false;

        security.pam.services.sudo_local = {
          touchIdAuth = true;
          reattach = true;
        };

        programs.nix-plist-manager = {
          enable = true;
          options.applications.systemSettings = {
            battery.options.wakeForNetworkAccess = "Never";
            general = {
              sharing = {
                contentCaching = false;
                printerSharing = false;
                remoteApplicationScripting = false;
                remoteManagement = false;
                screenSharing = false;
              };
              softwareUpdate = {
                automaticallyDownloadNewUpdatesWhenAvailable = true;
                automaticallyInstallApplicationUpdatesFromTheAppStore = true;
                automaticallyInstallMacOSUpdates = false;
                automaticallyInstallSystemDataFilesAndSecurityUpdates = true;
              };
            };
            lockScreen = {
              showPasswordHints = false;
              turnDisplayOffOnBatteryWhenInactive = "For 5 minutes";
              turnDisplayOffOnPowerAdapterWhenInactive = "For 20 minutes";
            };
            privacyAndSecurity = {
              advanced.requireAnAdministratorPasswordToAccessSystemWideSettings = true;
              analyticsAndImprovements = {
                shareMacAnalytics = false;
                shareWithAppDevelopers = false;
              };
            };
            sound.soundEffects.playSoundOnStartup = false;
            wiFi = {
              askToJoinHotspots = "Never";
              askToJoinNetworks = "Off";
            };
          };
        };

        system.defaults = {
          ActivityMonitor = {
            IconType = 6;
            OpenMainWindow = true;
            ShowCategory = 100;
            SortColumn = "CPUUsage";
            SortDirection = 0;
          };
          CustomSystemPreferences."/Library/Preferences/com.apple.SoftwareUpdate".AutomaticCheckEnabled =
            true;
          CustomUserPreferences = {
            "com.apple.DiskUtility".SidebarShowAllDevices = true;
            "com.apple.screencapture" = {
              location-screenshot = screenshots;
              location-screenrecording = screenshots;
            };
          };
          LaunchServices.LSQuarantine = true;
          NSGlobalDomain = {
            AppleICUForce24HourTime = true;
            ApplePressAndHoldEnabled = false;
            NSAutomaticWindowAnimationsEnabled = false;
            NSDisableAutomaticTermination = true;
            NSDocumentSaveNewDocumentsToCloud = false;
            NSNavPanelExpandedStateForSaveMode = true;
            NSNavPanelExpandedStateForSaveMode2 = true;
            NSUseAnimatedFocusRing = false;
            NSWindowResizeTime = 0.001;
            NSWindowShouldDragOnGesture = true;
            PMPrintingExpandedStateForPrint = true;
            PMPrintingExpandedStateForPrint2 = true;
            "com.apple.springing.delay" = 0.5;
            "com.apple.springing.enabled" = true;
          };
          desktopservices = {
            DSDontWriteNetworkStores = true;
            DSDontWriteUSBStores = true;
          };
          dock = {
            appswitcher-all-displays = true;
            expose-animation-duration = 0.0;
            mouse-over-hilite-stack = true;
            persistent-apps = [
              "${appdir}/Firefox.app"
              "${appdir}/Google Chrome.app"
              "${appdir}/Ghostty.app"
              "${appdir}/Claude.app"
              "${appdir}/ChatGPT.app"
              "${appdir}/Pi Roam.app"
              "${appdir}/Obsidian.app"
              "/System/Applications/Calendar.app"
              "${appdir}/Antigravity.app"
              "/System/Applications/Mail.app"
              "/System/Applications/Messages.app"
              "${appdir}/Bitwarden.app"
              "/Applications/Tailscale.app"
              "/Applications/Karabiner-Elements.app"
              "${user.programs.aerospace.package}/Applications/AeroSpace.app"
              "${appdir}/Tinycast.app"
            ];
            persistent-others = [ { folder = user.xdg.userDirs.download; } ];
            scroll-to-open = true;
            showhidden = true;
            showLaunchpadGestureEnabled = true;
          };
          finder = {
            _FXEnableColumnAutoSizing = true;
            _FXShowPosixPathInTitle = true;
            AppleShowAllFiles = true;
            CreateDesktop = false;
            FXPreferredViewStyle = "Nlsv";
            NewWindowTarget = "Home";
            QuitMenuItem = true;
          };
          iCal = {
            CalendarSidebarShown = true;
            "first day of week" = "Monday";
            "TimeZone support enabled" = false;
          };
          loginwindow = {
            DisableConsoleAccess = true;
            GuestEnabled = false;
          };
          magicmouse.MouseButtonMode = "TwoButton";
          screencapture = {
            disable-shadow = true;
            include-date = true;
            location = screenshots;
            save-selections = true;
            show-thumbnail = false;
            type = "png";
          };
          trackpad.TrackpadFourFingerPinchGesture = 2;
        };
      };

    homeManager =
      { config, lib, ... }:
      let
        off = names: lib.genAttrs names (_: false);
        screenshots = "${config.xdg.userDirs.pictures}/Screenshots";
      in
      {
        imports = [ inputs.nix-plist-manager.homeManagerModules.default ];

        home.activation.createScreenshotsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run mkdir -p ${lib.escapeShellArg screenshots}
        '';

        programs.nix-plist-manager = {
          enable = true;
          options.applications = {
            finder = {
              menuBar.view = {
                showPathBar = true;
                showStatusBar = true;
              };
              settings.advanced = {
                keepFoldersOnTop.inWindowsWhenSortingByName = true;
                removeItemsFromTheTrashAfter30Days = true;
                showAllFilenameExtensions = true;
                showWarningBeforeChangingAnExtension = false;
                whenPerformingASearch = "Search the Current Folder";
              };
            };
            systemSettings = {
              accessibility = {
                keyboard.stickyKeysOptions.pressTheShiftKeyFiveTimesToToggleStickyKeys = false;
                pointerControl.trackpadOptions.dragging = "Three Finger Drag";
              };
              appearance = {
                appearance = "Dark";
                allowWallpaperTintingInWindows = true;
                clickInTheScrollBarTo = "Jump to the spot that's clicked";
                iconAndWidgetStyle = "RegularDark";
                liquidGlass = 1.0;
                showScrollBars = "Always";
                sidebarIconSize = "Medium";
              };
              appleIntelligenceAndSiri.chatGpt.useExtension = false;
              desktopAndDock = {
                desktopAndStageManager = {
                  clickWallpaperToRevealDesktop = "Only in Stage Manager";
                  stageManager = false;
                };
                dock = {
                  animateOpeningApplications = false;
                  automaticallyHideAndShowTheDock = {
                    enabled = true;
                    delay = 0.0;
                    duration = 0.0;
                  };
                  minimizedWindowAnimation = "Scale Effect";
                  minimizeWindowsIntoApplicationIcon = true;
                  showSuggestedAndRecentAppsInDock = false;
                  size = 64;
                  windowTitleBarDoubleClickAction = "No Action";
                };
                hotCorners = {
                  bottomLeft.action = "-";
                  bottomRight.action = "-";
                  topLeft.action = "-";
                  topRight.action = "-";
                };
                missionControl = {
                  automaticallyRearrangeSpacesBasedOnMostRecentUse = false;
                  displaysHaveSeparateSpaces = false;
                  dragWindowsToTopOfScreenToEnterMissionControl = false;
                  groupWindowsByApplication = true;
                  shortcuts = {
                    applicationWindows = "-";
                    missionControl = "-";
                    showDesktop = "-";
                  };
                };
                widgets = {
                  dimWidgetsOnDesktop = "Never";
                  showWidgets = {
                    inStageManager = true;
                    onDesktop = true;
                  };
                };
                windows = {
                  askToKeepChangesWhenClosingDocuments = true;
                  closeWindowsWhenQuittingAnApplication = true;
                  dragWindowsToLeftOrRightEdgeOfScreenToTile = false;
                  dragWindowsToMenuBarToFillScreen = false;
                  holdOptionKeyWhileDraggingWindowsToTile = false;
                  preferTabsWhenOpeningDocuments = "Always";
                  tiledWindowsHaveMargins = false;
                };
              };
              displays.universalControl.allowPointerAndKeyboardToMoveBetweenNearbyDevices = false;
              general = {
                airDropAndContinuity = {
                  airDrop = "Contacts Only";
                  airPlayReceiver = false;
                  allowHandoffBetweenThisMacAndYourIcloudDevices = false;
                };
                languageAndRegion = {
                  firstDayOfWeek = "Monday";
                  measurementSystem = "Metric";
                  temperature = "Celsius (°C)";
                };
                sharing.bluetoothSharing.enable = false;
              };
              keyboard = {
                delayUntilRepeat = 15;
                keyboardNavigation = true;
                keyRepeatRate = 2;
                pressGlobeKeyTo = "Change Input Source";
                keyboardShortcuts = {
                  accessibility = off [
                    "cancelSpeech"
                    "decreaseContrast"
                    "hideOrShowPhrases"
                    "increaseContrast"
                    "invertColors"
                    "pauseOrResumeSpeech"
                    "pauseOrResumeTranscription"
                    "showAccessibilityControls"
                    "switchBetweenTranscribingComputerAudioAndMicrophone"
                    "toggleVisibility"
                    "turnKeepOnscreenOnOrOff"
                    "turnLiveCaptionsOnOrOff"
                    "turnLiveSpeechOnOrOff"
                    "turnSpeakItemUnderThePointerOnOrOff"
                    "turnSpeakSelectionOnOrOff"
                    "turnTypeToSpeakOnOrOff"
                    "turnTypingFeedbackOnOrOff"
                    "turnVoiceOverOnOrOff"
                  ];
                  appShortcuts.showHelpMenu = false;
                  display = off [
                    "decreaseDisplayBrightness"
                    "increaseDisplayBrightness"
                  ];
                  keyboard = off [
                    "changeTheWayTabMovesFocus"
                    "moveFocusToActiveOrNextWindow"
                    "moveFocusToNextWindow"
                    "moveFocusToStatusMenus"
                    "moveFocusToTheDock"
                    "moveFocusToTheFloatingWindow"
                    "moveFocusToTheMenuBar"
                    "moveFocusToTheWindowToolbar"
                    "showContextualMenu"
                    "turnKeyboardAccessOnOrOff"
                  ];
                  launchpadAndDock.turnDockHidingOnOff = false;
                  inputSources = {
                    selectNextSourceInInputMenu = "⌃⌥Space";
                    selectThePreviousInputSource = false;
                  };
                  missionControl = off (
                    [
                      "gameOverlay"
                      "moveLeftASpace"
                      "moveRightASpace"
                      "quickNote"
                      "turnDoNotDisturbOnOff"
                      "turnStageManagerOnOff"
                    ]
                    ++ map (number: "switchToDesktop${toString number}") (lib.range 1 9)
                  );
                  screenshots = off [
                    "askSiriAboutActiveWindow"
                    "askSiriAboutSelectedArea"
                    "copyPictureOfScreenToTheClipboard"
                    "copyPictureOfSelectedAreaToTheClipboard"
                    "savePictureOfScreenAsAFile"
                    "savePictureOfSelectedAreaAsAFile"
                    "screenshotAndRecordingOptions"
                  ];
                  spotlight = off [
                    "showFinderSearchWindow"
                    "showSpotlightSearch"
                  ];
                  windows = off [
                    "arrangeBottomAndTop"
                    "arrangeInQuarters"
                    "arrangeLeftAndRight"
                    "arrangeRightAndLeft"
                    "arrangeTopAndBottom"
                    "center"
                    "fill"
                    "fullScreenTileLeft"
                    "fullScreenTileRight"
                    "minimize"
                    "returnToPreviousSize"
                    "tileBottomHalf"
                    "tileBottomLeftQuarter"
                    "tileBottomRightQuarter"
                    "tileLeftHalf"
                    "tileRightHalf"
                    "tileTopHalf"
                    "tileTopLeftQuarter"
                    "tileTopRightQuarter"
                    "zoom"
                  ];
                };
                textInput = {
                  addPeriodWithDoubleSpace = false;
                  capitalizeWordsAutomatically = false;
                  correctSpellingAutomatically = false;
                  inputSources = [
                    "com.apple.keylayout.US"
                    "com.apple.keylayout.Bulgarian-Phonetic"
                  ];
                  showSuggestedReplies = false;
                  useSmartQuotesAndDashes = false;
                };
              };
              menuBar = {
                airdrop = false;
                autoHideAndShowTheMenuBar = "In Full Screen Only";
                batteryOptions.showPercentage = true;
                bluetooth = true;
                clock = {
                  displayTheTimeWithSeconds = true;
                  showAmPm = false;
                  showDate = true;
                  showTheDayOfTheWeek = true;
                  style = "Digital";
                };
                display = "Don't Show";
                focusModes = "Don't Show";
                nowPlaying = "Don't Show";
                siri = false;
                sound = "Always Show";
              };
              notifications = {
                allowNotifications = {
                  whenMirroringOrSharingTheDisplay = "Notifications Off";
                  whenTheDisplayIsSleeping = false;
                  whenTheScreenIsLocked = false;
                };
                notificationCenter.showPreviews = "When Unlocked";
              };
              printersAndScanners.defaultPaperSize = "A4";
              privacyAndSecurity.appleAdvertising.personalizedAds = false;
              sound.soundEffects = {
                alertVolume = 0.0;
                playFeedbackWhenVolumeIsChanged = false;
                playUserInterfaceSoundEffects = false;
              };
              spotlight = {
                helpAppleImproveSearch = false;
                resultsFromClipboard = false;
              };
              trackpad = {
                moreGestures = {
                  appExpose = "Swipe Down with Four Fingers";
                  missionControl = "Swipe Up with Four Fingers";
                  notificationCenter = true;
                  showDesktop = true;
                  swipeBetweenFullScreenApplications = "Swipe Left or Right with Four Fingers";
                  swipeBetweenPages = "Scroll Left or Right with Two Fingers";
                };
                pointAndClick = {
                  click = "Medium";
                  forceClickAndHapticFeedback = false;
                  lookUpAndDataDetectors = "Tap with Three Fingers";
                  secondaryClick = "Click or Tap with Two Fingers";
                  tapToClick = true;
                  trackingSpeed = 1.0;
                };
                scrollAndZoom = {
                  naturalScrolling = true;
                  rotate = true;
                  smartZoom = true;
                  zoomInOrOut = true;
                };
              };
            };
          };
        };
      };
  };
}
