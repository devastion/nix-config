{
  macos.obsidian = {
    homebrewCasks = [ "obsidian" ];
    homeManager =
      {
        config,
        lib,
        pkgs,
        user,
        ...
      }:
      let
        vaultRelPath = "Library/Mobile Documents/iCloud~md~obsidian/Documents/${user.notesVault}";
        vaultDir = "${config.home.homeDirectory}/${vaultRelPath}";
        folders = [
          "Inbox"
          "Daily"
          "Projects"
          "Areas"
          "Resources"
          "Archive"
          "Attachments"
          "Templates"
        ];
        dailyTemplate = pkgs.writeText "obsidian-daily-template.md" ''
          # {{title}}

          ## Focus

          - [ ]

          ## Notes
        '';
        settings = {
          corePlugins = [
            "backlink"
            "bases"
            "bookmarks"
            "canvas"
            "command-palette"
            {
              name = "daily-notes";
              settings = {
                folder = "Daily";
                format = "YYYY/MM/YYYY-MM-DD";
                template = "Templates/Daily.md";
              };
            }
            "editor-status"
            "file-explorer"
            "file-recovery"
            "global-search"
            "graph"
            "note-composer"
            "outgoing-link"
            "outline"
            "page-preview"
            "properties"
            "tag-pane"
            "switcher"
            {
              name = "templates";
              settings = {
                folder = "Templates";
                dateFormat = "YYYY-MM-DD";
                timeFormat = "HH:mm";
              };
            }
            "word-count"
          ];
          app = {
            promptDelete = false;
            vimMode = user.viMode;
            showLineNumber = true;
            showIndentGuide = true;
            useMarkdownLinks = true;
            attachmentFolderPath = "Attachments";
            newFileLocation = "folder";
            newFileFolderPath = "Inbox";
            showUnsupportedFiles = true;
            settingsPopoutWindow = false;
          };
          appearance = {
            textFontFamily = "SF Pro Text, -apple-system, BlinkMacSystemFont, sans-serif";
            interfaceFontFamily = "SF Pro Text, -apple-system, BlinkMacSystemFont, sans-serif";
            monospaceFontFamily = config.stylix.fonts.monospace.name;
          };
        };
      in
      {
        programs.obsidian = {
          enable = true;
          package = null;
          cli.enable = true;
          vaults = lib.mkIf (user.notesVault != null) {
            ${user.notesVault} = {
              target = vaultRelPath;
              inherit settings;
            };
          };
        };
        stylix.targets.obsidian.enable = true;
        home.activation.obsidianVaultSeed = lib.mkIf (user.notesVault != null) (
          lib.hm.dag.entryAfter [ "linkGeneration" ] ''
            run mkdir -p ${lib.escapeShellArgs (map (folder: "${vaultDir}/${folder}") folders)}
            daily=${lib.escapeShellArg "${vaultDir}/Templates/Daily.md"}
            [[ -e $daily || -L $daily ]] || run install -m 0644 ${dailyTemplate} "$daily"
          ''
        );
      };
  };
}
