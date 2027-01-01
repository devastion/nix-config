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
  den.schema.user.options = {
    homeStateVersion = optional "Home Manager release this user's home on a host was first set up with. Set it per host, under the host's `users.<name>`, for every user with a Home Manager home. Never change it.";
    fullName = optional "Name on Git commits.";
    email = optional "Email on Git commits.";
    repositoriesDir = optional "Folder that holds this user's Git repositories, relative to home.";
    notesVault = optional "Name of this user's Obsidian vault.";
    viMode = mkOption {
      type = types.bool;
      default = false;
      description = "Use Vim keys in apps that offer them.";
    };
    theme = mkOption {
      type = types.enum [ "tokyonight_night" ];
      default = "tokyonight_night";
      description = "Tokyo Night variant whose tokyonight.nvim extras theme Ghostty, tmux, bat, delta, eza, fzf, lazygit, Yazi, Zathura, Codex, Claude Code and Pi, and the name of the generated Obsidian theme. It must match the Stylix scheme.";
    };
    gitIdentities = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            directory = mkOption {
              type = types.str;
              description = "Folder whose repositories use this identity, relative to home.";
            };
            email = mkOption { type = types.str; };
            name = optional "Optional override for the commit author name.";
          };
        }
      );
      default = { };
      description = "Commit identities for Git, each applied to the repositories under its folder.";
    };
    hasSshKey = mkOption {
      type = types.bool;
      default = false;
      description = "Whether this host holds a private SSH key for this user, in its secrets as users/<user>/ssh_key. The key is used to log in and to sign commits. Set it per host, and include network.ssh-client.";
    };
    sshKeys = mkOption {
      type = types.attrsOf types.str;
      default = { };
      description = "Public keys that may log in as this user, by the machine that holds them.";
    };
  };
}
