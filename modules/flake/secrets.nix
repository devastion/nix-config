{ den, lib, ... }:
let
  hosts = lib.concatMapAttrs (_: lib.id) den.hosts;
  outputs = lib.concatMapAttrsStringSep "\n" (
    name: host: "${name}) output=${lib.head host.intoAttr} ;;"
  ) hosts;
in
{
  perSystem =
    { inputs', pkgs, ... }:
    {
      packages.secrets = pkgs.writeShellApplication {
        name = "secrets";
        runtimeInputs = [
          inputs'.nix-secrets.packages.nix-secrets
          pkgs.age-plugin-se
        ];
        text = ''
          umask 077
          export NVIM_SECRET=1
          case ''${1-} in
          ${outputs}
          *)
            echo "Usage: nix run .#secrets -- <${lib.concatStringsSep "|" (lib.attrNames hosts)}> <edit NAME | rekey --all>" >&2
            echo "Run it from the root of nix-config. Set SECRETS_IDENTITY to use only that key file." >&2
            exit 1
            ;;
          esac
          host=$1
          shift
          storage=modules/den/hosts/$host/secrets
          config=''${XDG_CONFIG_HOME:-$HOME/.config}
          if [[ -n ''${SECRETS_IDENTITY-} ]]; then
            identities=(--identity "$SECRETS_IDENTITY")
          else
            identities=(--identity "$config/sops/age/keys.txt" --identity "$config/nix-secrets/editor.txt")
          fi
          run() {
            nix-secrets "$@" --flake ".#$host" --output-name "$output" --storage "$storage" "''${identities[@]}"
          }

          if [[ ''${1-} != edit || $OSTYPE != darwin* ]]; then
            run "$@"
          else
            name=''${2:?Name the secret to edit.}
            tmp=$(mktemp -d)
            trap 'rm -rf "$tmp"' EXIT
            trap 'exit 1' HUP INT TERM
            if [[ -e $storage/$name.enc ]]; then
              run decrypt "$name" --output "$tmp/value"
            else
              nix eval --json ".#$output.$host.config.security.nix-secrets.secrets" --apply builtins.attrNames |
                grep -qF "\"$name\"" || { echo "No configuration of $host declares $name." >&2; exit 1; }
              touch "$tmp/value"
            fi
            cp "$tmp/value" "$tmp/before"
            read -ra editor <<< "''${EDITOR:-vi}"
            case ''${editor[0]##*/} in
              vi | vim | nvim) editor+=(-n -i NONE -c "set noundofile nobackup nowritebackup") ;;
            esac
            "''${editor[@]}" "$tmp/value"
            if cmp -s "$tmp/before" "$tmp/value"; then
              echo "$name is unchanged."
              exit 0
            fi
            [[ -s $tmp/value ]] || { echo "An empty value isn't saved." >&2; exit 1; }
            run edit "$name" < "$tmp/value"
          fi
          if [[ -e .git ]]; then git add -- "$storage"; fi
        '';
      };
    };
}
