{ lib, ... }:
{
  network.firewall.settings.lanInterfaces = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Home network interfaces that services are opened on. Empty means Tailscale only.";
  };

  network.firewall.nixos =
    {
      config,
      host,
      openPorts,
      ...
    }:
    let
      portsFor = protocol: map (entry: entry.port) (lib.filter (e: e.protocol == protocol) openPorts);
      tcpPorts = portsFor "tcp";
      udpPorts = portsFor "udp";
      interfaces = [
        config.services.tailscale.interfaceName
      ]
      ++ host.settings.network.firewall.lanInterfaces;
    in
    {
      networking.nftables.enable = true;
      networking.firewall.interfaces = lib.genAttrs interfaces (_: {
        allowedTCPPorts = tcpPorts;
        allowedUDPPorts = udpPorts;
      });
    };
}
