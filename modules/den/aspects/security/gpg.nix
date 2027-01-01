{ lib, ... }:
{
  security.gpg = {
    persist.home = [
      {
        directory = ".local/share/gnupg";
        mode = "0700";
      }
    ];

    provides.to-hosts =
      { user, ... }:
      {
        darwin =
          { config, pkgs, ... }:
          let
            inherit (config.home-manager.users.${user.userName}.programs) gpg;
            secretName = "users/${user.userName}/gpg_key";
            secret = config.security.nix-secrets.secrets.${secretName};
            importKey = pkgs.writeShellScript "import-gpg-key" ''
              set -euo pipefail
              gpg=(${lib.getExe gpg.package} --homedir ${lib.escapeShellArg gpg.homedir} --batch --quiet)
              key=${lib.escapeShellArg secret.path}
              ownertrust=$("''${gpg[@]}" --with-colons --import-options show-only --import "$key" |
                ${lib.getExe pkgs.gawk} -F: '$1 == "sec" { primary = 1 } $1 == "fpr" && primary { print $10 ":6:"; primary = 0 }')
              [[ -n $ownertrust ]]
              "''${gpg[@]}" --import "$key"
              "''${gpg[@]}" --import-ownertrust <<< "$ownertrust"
            '';
          in
          {
            security.nix-secrets.secrets.${secretName}.owner = user.userName;
            system.activationScripts.postActivation.text = lib.mkOrder 1600 ''
              launchctl asuser "$(id -u ${user.userName})" sudo -u ${user.userName} --set-home ${importKey} ||
                echo "warning: could not import the GPG key from ${secret.path}" >&2
            '';
          };
      };

    homeManager =
      { config, pkgs, ... }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin;
      in
      {
        launchd.agents = lib.mkIf isDarwin { gpg-agent.enable = lib.mkForce false; };
        services.gpg-agent = {
          enable = true;
          pinentry.package = if isDarwin then pkgs.pinentry_mac else pkgs.pinentry-gnome3;
          defaultCacheTtl = 3600;
          maxCacheTtl = 14400;
          noAllowExternalCache = true;
        };
        programs.gpg = {
          enable = true;
          homedir = "${config.xdg.dataHome}/gnupg";
          settings = {
            keyserver = "hkps://keys.openpgp.org";
            no-greeting = true;
            throw-keyids = true;
          };
        };
      };
  };
}
