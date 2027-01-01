{ lib, ... }:
let
  inherit (lib) mkOption types;
  optional =
    description:
    mkOption {
      type = types.nullOr types.str;
      default = null;
      inherit description;
    };
in
{
  den.schema.host =
    { config, ... }:
    {
      options = {
        stateVersion = mkOption {
          type = types.either types.str types.int;
          description = "Release this host was installed with: a string on NixOS, an integer on nix-darwin. Never change it.";
        };
        checkout = optional "Path of this repo on the host. When set, Neovim's config is linked to it and edits apply without a rebuild.";
        displayName = optional "Human-friendly name for this machine.";
        domain = optional "Base domain whose subdomains serve this host's web apps.";
        addressOf = mkOption {
          type = types.functionTo (types.nullOr types.str);
          readOnly = true;
          default =
            app:
            if app.fqdn != null then
              app.fqdn
            else if config.domain != null then
              "${app.name}.${config.domain}"
            else
              null;
          description = "Address of a web app that this host serves, or null without a `domain` or `fqdn`.";
        };
      };
    };
}
