/*
  @menu
  displayname = "VPN";
  icon = "network-vpn-symbolic";
  order = 30;
  description = "WireGuard portal with directory login. Users sign in with their normal account and download client configurations from the portal.";
  category = "05-Network";
*/

{ self, ... }:

{
  flake.modules.nixos.system-vpn =
    { ... }:
    {
      imports = [ self.modules.nixos.system-vpn-backend ];

      config = {
        # @option widget = "switch"; label = "Enable VPN"; group = "VPN";
        ojuny.vpn.enable = false;

        # @option widget = "text"; label = "VPN subdomain"; group = "VPN"; description = "Subdomain label for the portal. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.vpn.hostName = "vpn";

        # @option widget = "spin"; label = "Portal port"; group = "VPN"; min = 1; max = 65535;
        ojuny.vpn.port = 8888;

        # @option widget = "text"; label = "Interface"; group = "VPN"; advanced = true; description = "WireGuard interface name. The portal creates and owns the interface.";
        ojuny.vpn.interface = "wg0";

        # @option widget = "text"; label = "VPN address"; group = "VPN"; advanced = true; description = "Interface address in CIDR form. Peers are assigned addresses from the same network.";
        ojuny.vpn.address = "10.44.0.1/24";

        # @option widget = "text"; label = "External endpoint"; group = "VPN"; description = "Public hostname or IP clients connect to. Leave empty to detect the public address automatically.";
        ojuny.vpn.externalHost = "";

        # @option widget = "switch"; label = "Detect public endpoint"; group = "VPN"; description = "Use the detected public address for client configurations when no external endpoint is set.";
        ojuny.vpn.autoEndpoint = true;

        # @option widget = "text"; label = "Extra client networks"; group = "VPN"; advanced = true; description = "Comma separated networks clients may also route through the VPN (for example 192.168.2.0/24 or 0.0.0.0/0). The VPN network and the server address are always included.";
        ojuny.vpn.additionalAllowedIPs = "";

        # @option widget = "spin"; label = "Listen port"; group = "VPN"; min = 1; max = 65535; description = "WireGuard UDP port opened in the firewall. Set the same port on the interface in the portal.";
        ojuny.vpn.listenPort = 51820;

        # @option widget = "switch"; label = "Open firewall"; group = "VPN";
        ojuny.vpn.openFirewall = true;
      };
    };
}
