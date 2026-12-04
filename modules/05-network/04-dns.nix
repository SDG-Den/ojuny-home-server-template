/*
  @menu
  displayname = "DNS";
  icon = "network-server-symbolic";
  order = 40;
  description = "Local DNS records for enabled services";
  category = "05-Network";
*/

{ self, ... }:

{
  flake.modules.nixos.system-dns =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-dns-backend ];

      config = {
        # @option widget = "text"; label = "Domain"; group = "DNS";
        ojuny.dns.domain = "lan";

        # @option widget = "list"; label = "Upstream servers"; itemLabel = "Server"; addLabel = "Add server"; group = "DNS";
        ojuny.dns.upstreams = [
          "1.1.1.1"
          "8.8.8.8"
        ];

        # @option widget = "text"; label = "Record address"; group = "DNS"; advanced = true; description = "Empty uses the network page address.";
        ojuny.dns.address = "";
      };
    };
}
