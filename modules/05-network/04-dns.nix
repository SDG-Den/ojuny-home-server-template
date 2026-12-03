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
    { config, lib, ... }:
    {
      imports = [ self.modules.nixos.system-dns-backend ];

      options.ojuny.dns = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run the local DNS server.";
        };

        domain = lib.mkOption {
          type = lib.types.str;
          default = "lan";
          description = "Local DNS domain.";
        };

        upstreams = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "1.1.1.1"
            "8.8.8.8"
          ];
          description = "Upstream DNS servers.";
        };

        address = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Address for generated records. Empty uses ojuny.network.address.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the DNS port.";
        };
      };

      config = {
        # @option widget = "switch"; label = "Enable DNS"; group = "DNS";
        ojuny.dns.enable = false;

        # @option widget = "text"; label = "Domain"; group = "DNS";
        ojuny.dns.domain = "lan";

        # @option widget = "list"; label = "Upstream servers"; itemLabel = "Server"; addLabel = "Add server"; group = "DNS";
        ojuny.dns.upstreams = [
          "1.1.1.1"
          "8.8.8.8"
        ];

        # @option widget = "text"; label = "Record address"; group = "DNS"; advanced = true; description = "Empty uses the network page address.";
        ojuny.dns.address = "";

        # @option widget = "switch"; label = "Open firewall"; group = "DNS";
        ojuny.dns.openFirewall = true;
      };
    };
}
