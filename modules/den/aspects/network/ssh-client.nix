{ lib, ... }:
{
  network.ssh-client = {
    persist.home = [ ".local/state/ssh" ];

    provides.to-hosts =
      { user, ... }:
      {
        os.security.nix-secrets.secrets = lib.mkIf user.hasSshKey {
          "users/${user.userName}/ssh_key".owner = user.userName;
        };
      };

    homeManager =
      {
        config,
        osConfig,
        pkgs,
        user,
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
      in
      {
        services.ssh-agent.enable = isLinux;

        programs.ssh = {
          enable = true;
          enableDefaultConfig = false;
          settings = {
            "github.com" = {
              User = "git";
              StrictHostKeyChecking = "yes";
              UserKnownHostsFile = "${config.xdg.configHome}/ssh/known_hosts_github";
            };
            "*" = {
              AddKeysToAgent = "4h";
              ControlMaster = "auto";
              ControlPath = "${config.xdg.stateHome}/ssh/control-%C";
              ControlPersist = "10m";
              ServerAliveInterval = 60;
              UserKnownHostsFile = "${config.xdg.stateHome}/ssh/known_hosts";
            }
            // lib.optionalAttrs user.hasSshKey {
              IdentityFile = osConfig.security.nix-secrets.secrets."users/${user.userName}/ssh_key".path;
              IdentitiesOnly = true;
            }
            // lib.optionalAttrs isDarwin {
              IgnoreUnknown = "UseKeychain";
              UseKeychain = "yes";
            };
          };
        };

        xdg.stateFile."ssh/.keep".text = "";
        xdg.configFile."ssh/known_hosts_github".text = ''
          github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl
          github.com ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBEmKSENjQEezOmxkZMy7opKgwFB9nkt5YRrYMjNuG5N87uRgg6CLrbo5wAdT/y6v0mKV0U2w0WZ2YB/++Tpockg=
          github.com ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCj7ndNxQowgcQnjshcLrqPEiiphnt+VTTvDP6mHBL9j1aNUkY4Ue1gvwnGLVlOhGeYrnZaMgRK6+PKCUXaDbC7qtbW8gIkhL7aGCsOr/C56SJMy/BCZfxd1nWzAOxSDPgVsmerOBYfNqltV9/hWCqBywINIR+5dIg6JTJ72pcEpEjcYgXkE2YEFXV1JHnsKgbLWNlhScqb2UmyRkQyytRLtL+38TGxkxCflmO+5Z8CSSNY7GidjMIZ7Q4zMjA2n1nGrlTDkzwDCsw+wqFPGQA179cnfGWOWRVruj16z6XyvxvjJwbz0wQZ75XK5tKSb7FNyeIEs4TT4jk+S4dhPeAUC5y+bDYirYgM4GC7uEnztnZyaVWQ7B381AK4Qdrwt51ZqExKbQpTUNn+EjqoTwvqNj4kqx5QUCI0ThS/YkOxJCXmPUWZbhjpCg56i+2aB6CmK2JGhn57K5mj0MNdBXA4/WnwH6XoPWJzK5Nyu2zB3nAZp+S5hpQs+p1vN1/wsjk=
        '';
      };
  };
}
