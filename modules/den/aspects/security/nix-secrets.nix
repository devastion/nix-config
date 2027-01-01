{ inputs, lib, ... }:
{
  flake-file.inputs.nix-secrets.url = "github:unnamed-systems/nix-secrets/v0.14.0";

  security.nix-secrets = {
    nixos.imports = [ inputs.nix-secrets.nixosModules.default ];

    darwin =
      {
        config,
        pkgs,
        userSecrets,
        ...
      }:
      let
        waitForSecrets = pkgs.writeShellScript "wait-for-secrets" ''
          for _ in {1..60}; do
            job=$(launchctl print system/${config.launchd.labelPrefix}.nix-secrets-activate 2>/dev/null || true)
            if [[ $job == *"state = not running"* && $job == *"last exit code = 0"* ]]; then
              exit 0
            fi
            sleep 0.5
          done
          echo "warning: the secrets weren't decrypted within 30 seconds; run: sudo launchctl print system/${config.launchd.labelPrefix}.nix-secrets-activate" >&2
        '';
      in
      {
        imports = [ inputs.nix-secrets.darwinModules.default ];
        security.nix-secrets.secrets = lib.genAttrs userSecrets (_: {
          owner = config.system.primaryUser;
        });
        system.activationScripts.postActivation.text = lib.mkOrder 1500 ''
          ${waitForSecrets}
        '';
      };

    os =
      { host, ... }:
      {
        security.nix-secrets = {
          enable = true;
          installPackage = false;
          storage = ../../hosts + "/${host.name}/secrets";
          identityPaths = lib.mkDefault [ "/etc/sops-nix-key" ];
          recipientAliases = {
            editor = "age1se1qfdmkggqlhv8aq6j4xusryp3fkf45srukhd8rcqu8tducjjz3mkfzy747tf";
            devastion = "age1m3enm6ygdhpyu8thr8y76xyyuwu8ej3t4f4cx57kutaletr7kuzqh39rv8";
            ideapad = "age125mtcn45a4x6czpkkfmm6yx8ve3r6r5a2yskcpcws2jmr06k9ppq9gs2cd";
            macbook = "age1kkuvwf9v29gf373dz8rvn6ctcr4efa3uzhrgsehd2sk5ms8d6guqcrcymd";
          };
          defaultRecipients = [
            "devastion"
            "editor"
            host.name
          ];
        };
      };
  };
}
