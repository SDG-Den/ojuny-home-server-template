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

        # @option widget = "text"; label = "Interface"; group = "VPN"; advanced = true; description = "WireGuard interface name. Create the interface once in the portal UI; clients of a trusted interface reach the proxy.";
        ojuny.vpn.interface = "wg0";

        # @option widget = "spin"; label = "Listen port"; group = "VPN"; min = 1; max = 65535; description = "WireGuard UDP port opened in the firewall. Set the same port on the interface in the portal.";
        ojuny.vpn.listenPort = 51820;

        # @option widget = "switch"; label = "Open firewall"; group = "VPN";
        ojuny.vpn.openFirewall = true;
      };
    };
}
