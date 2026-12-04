/*
  @menu
  displayname = "DNS";
  icon = "network-server-symbolic";
  order = 40;
  description = "Local DNS records for enabled services using the Network domain";
  category = "05-Network";
*/

{ self, ... }:

{
  flake.modules.nixos.system-dns =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-dns-backend ];

      config = {
        # @option widget = "list"; label = "Upstream servers"; itemLabel = "Server"; addLabel = "Add server"; group = "DNS"; description = "Upstream resolvers used when Pi-hole is disabled.";
        ojuny.dns.upstreams = [
          "1.1.1.1"
          "8.8.8.8"
        ];

        # @option widget = "text"; label = "Record address"; group = "DNS"; advanced = true; description = "Address for generated records. Empty uses the Network page address. Set this explicitly when using DHCP, because a DHCP address can change.";
        ojuny.dns.address = "";
      };
    };
}
