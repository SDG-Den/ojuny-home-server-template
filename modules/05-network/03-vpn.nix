/*
  @menu
  displayname = "VPN";
  icon = "network-vpn-symbolic";
  order = 30;
  description = "WireGuard server and clients. The server key is generated when missing; use ojuny-wireguard-pubkey to print the public key.";
  category = "05-Network";
*/

{ self, ... }:

{
  flake.modules.nixos.system-vpn =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-vpn-backend ];

      config = {
        # @option widget = "switch"; label = "Enable VPN"; group = "WireGuard";
        ojuny.vpn.enable = false;

        # @option widget = "text"; label = "Interface"; group = "WireGuard"; advanced = true;
        ojuny.vpn.interface = "wg0";

        # @option widget = "text"; label = "Server address"; group = "WireGuard";
        ojuny.vpn.address = "10.44.0.1/24";

        # @option widget = "spin"; label = "Listen port"; group = "WireGuard"; min = 1; max = 65535;
        ojuny.vpn.listenPort = 51820;

        # @option widget = "text"; label = "Private key file"; group = "WireGuard"; advanced = true; description = "Generated when missing. Print the matching public key with ojuny-wireguard-pubkey.";
        ojuny.vpn.privateKeyFile = "/var/lib/ojuny/wireguard/private.key";

        # @option widget = "switch"; label = "Open firewall"; group = "WireGuard";
        ojuny.vpn.openFirewall = true;

        # @option widget = "switch"; label = "Trust VPN interface"; group = "WireGuard";
        ojuny.vpn.trustInterface = true;

        # @option widget = "table-list"; label = "Peers"; columns = [ "publicKey" "allowedIPs" "endpoint" "persistentKeepalive" ]; columnTypes = [ "str" "str" "str" "int" ]; addLabel = "Add peer"; group = "Peers";
        ojuny.vpn.peers = [ ];
      };
    };
}
