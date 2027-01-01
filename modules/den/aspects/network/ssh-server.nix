{ lib, network, ... }:
{
  network.ssh-server = {
    includes = [ network.firewall ];
    openPorts = 22;

    nixos =
      { host, ... }:
      {
        services.openssh = {
          enable = true;
          openFirewall = false;
          authorizedKeysInHomedir = false;
          settings = {
            AllowUsers = map (user: user.userName) (
              lib.filter (user: user.sshKeys != { }) (lib.attrValues host.users)
            );
            AuthenticationMethods = "publickey";
            KbdInteractiveAuthentication = false;
            PasswordAuthentication = false;
            PermitRootLogin = "no";
            AllowAgentForwarding = false;
            MaxAuthTries = 3;
            ClientAliveInterval = 300;
            ClientAliveCountMax = 2;
          };
        };
      };

    provides.to-users.user =
      { user, ... }:
      {
        openssh.authorizedKeys.keys = lib.attrValues user.sshKeys;
      };
  };
}
