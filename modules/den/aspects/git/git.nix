{ git, lib, ... }:
{
  git.git.includes = [ git.aliases ];

  git.git.persist =
    { user, ... }:
    {
      home = lib.optional (user.repositoriesDir != null) user.repositoriesDir;
    };

  git.git.homeManager =
    {
      config,
      osConfig,
      pkgs,
      user,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) isDarwin;
      colors = config.lib.stylix.colors.withHashtag;
      emails = lib.unique (
        lib.filter (email: email != null) (
          [ user.email ] ++ map (identity: identity.email) (lib.attrValues user.gitIdentities)
        )
      );
      allowedSigners = lib.concatMapStrings (
        key: "${lib.concatStringsSep "," emails} namespaces=\"git\" ${key}\n"
      ) (lib.attrValues user.sshKeys);
    in
    {
      home.packages = [ pkgs.git-absorb ];
      home.sessionVariables.GIT_CONFIG_NOSYSTEM = "1";

      programs.zsh.localVariables._git_aliases = lib.filter (
        name: builtins.match "[a-z0-9][a-z0-9-]*" name != null
      ) (lib.attrNames config.programs.git.settings.alias);

      programs.git = {
        enable = true;
        settings = {
          user = {
            name = user.fullName;
            inherit (user) email;
          };
          init.defaultBranch = "main";
          absorb = {
            maxStack = 50;
            oneFixupPerCommit = true;
            autoStageIfNothingStaged = true;
          };
          alias.ab = "absorb --and-rebase";
          url = lib.mkIf isDarwin {
            "git@github.com:".pushInsteadOf = "https://github.com/";
            "git@gist.github.com:".pushInsteadOf = "https://gist.github.com/";
          };
          core = {
            untrackedCache = true;
            fsmonitor = isDarwin;
          };
          pull.rebase = true;
          fetch.prune = true;
          transfer.fsckObjects = true;
          rerere.enabled = true;
          rebase = {
            autoStash = true;
            autoSquash = true;
            updateRefs = true;
            missingCommitsCheck = "error";
          };
          push = {
            autoSetupRemote = true;
            followTags = true;
            negotiate = true;
            useForceIfIncludes = true;
          };
          branch = {
            sort = "-committerdate";
            autoSetupRebase = "remote";
          };
          tag.sort = "-version:refname";
          log = {
            date = "iso-local";
            follow = true;
          };
          column.ui = "auto";
          commit.verbose = true;
          help.autocorrect = "prompt";
          status.submoduleSummary = true;
          diff = {
            algorithm = "histogram";
            colorMoved = "zebra";
            colorMovedWS = "allow-indentation-change";
            mnemonicPrefix = true;
            submodule = "log";
            tool = "nvimdiff";
            image.textconv = lib.getExe pkgs.chafa;
          };
          difftool.prompt = false;
          mergetool = {
            prompt = false;
            keepBackup = false;
          };
          merge = {
            tool = "nvimdiff";
            conflictStyle = "zdiff3";
          };
          color = {
            diff = {
              meta = "${colors.base0D} bold";
              frag = "${colors.base0E} bold";
              func = colors.base0C;
              old = "${colors.base08} bold";
              new = "${colors.base0B} bold";
              commit = "${colors.base0A} bold";
              whitespace = "${colors.base08} reverse";
              oldMoved = "${colors.base09} bold";
              newMoved = "${colors.base0C} bold";
              oldMovedDimmed = "${colors.base09} dim";
              newMovedDimmed = "${colors.base0C} dim";
              context = colors.base05;
              contextDimmed = colors.base04;
            };
            status = {
              added = colors.base0B;
              changed = colors.base0A;
              untracked = colors.base08;
            };
            branch.current = "${colors.base0B} bold";
            decorate = {
              HEAD = "${colors.base0C} bold";
              branch = colors.base0B;
              remoteBranch = colors.base08;
              tag = colors.base0A;
            };
          };
        };
        signing = {
          inherit allowedSigners;
        }
        // lib.optionalAttrs user.hasSshKey {
          format = "ssh";
          key = osConfig.security.nix-secrets.secrets."users/${user.userName}/ssh_key".path;
          signByDefault = true;
        };
        includes = lib.mapAttrsToList (_: identity: {
          condition = "gitdir/i:~/${identity.directory}/";
          contents.user = {
            inherit (identity) email;
          }
          // lib.optionalAttrs (identity.name != null) { inherit (identity) name; };
        }) user.gitIdentities;

        ignores = [
          ".DS_Store"
          "._*"
          ".Spotlight-V100"
          ".Trashes"
          "*.swp"
          "*.swo"
          "*~"
          ".env"
          ".env.*"
          "!.env.example"
          "!.env.sample"
          "!.env.template"
          "*.pem"
          "*.key"
          "result"
          "result-*"
          "__pycache__/"
          ".venv/"
          ".pytest_cache/"
          ".ruff_cache/"
          ".direnv/"
        ];

        attributes = [
          "* text=auto"
          "*.go diff=golang"
          "*.rs diff=rust"
          "*.py diff=python"
          "*.rb diff=ruby"
          "*.php diff=php"
          "*.md diff=markdown"
          "*.css diff=css"
          "*.html diff=html"
        ]
        ++ map (ext: "*.${ext} diff=image") [
          "png"
          "jpg"
          "jpeg"
          "gif"
          "webp"
        ]
        ++ map (ext: "*.${ext} binary") [
          "ico"
          "pdf"
          "zip"
          "gz"
          "tgz"
          "7z"
          "bz2"
          "xz"
          "zst"
          "ttf"
          "otf"
          "mp3"
          "mp4"
          "mov"
          "wasm"
          "woff"
          "woff2"
        ];
      };
    };
}
