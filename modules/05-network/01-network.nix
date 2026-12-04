/*
  @menu
  displayname = "Network";
  icon = "network-wired-symbolic";
  order = 10;
  description = "Server addressing, interface and resolvers. DNS and proxy use the top-level domain and require a stable IPv4 address.";
  category = "05-Network";
*/

{ self, ... }:

{
  flake.modules.nixos.system-networking =
    { config, lib, ... }:
    {
      imports = [ self.modules.nixos.system-networking-backend ];

      config = {
        # @option widget = "dropdown"; label = "Addressing"; group = "Addressing"; choices = [ "dhcp" "static" ]; description = "Use DHCP or a static IPv4 address.";
        ojuny.network.mode = "static";

        # @option widget = "text"; label = "Interface"; group = "Addressing"; description = "Primary network interface used by the server.";
        ojuny.network.interface = "eth0";

        # @option widget = "text"; label = "Top-level domain"; group = "Domain"; description = "Top-level local domain. Services are addressed as <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.domain = "lan";

        # @option widget = "text"; label = "IPv4 address"; group = "Static"; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static"; description = "Static IPv4 address. Required for generated DNS records and proxy hostnames, because DHCP addresses can change.";
        ojuny.network.address = "192.168.2.253";

        # @option widget = "spin"; label = "Prefix length"; group = "Static"; min = 1; max = 32; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static"; description = "Subnet prefix length for the static address.";
        ojuny.network.prefixLength = 24;

        # @option widget = "text"; label = "Gateway"; group = "Static"; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static"; description = "Default gateway for the static address.";
        ojuny.network.gateway = "192.168.2.1";

        # @option widget = "list"; label = "DNS servers"; itemLabel = "Server"; addLabel = "Add server"; group = "Static"; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static"; description = "Resolvers configured on the interface for static addressing.";
        ojuny.network.dns = [
          "1.1.1.1"
          "8.8.8.8"
        ];

        networking.useDHCP = config.ojuny.network.mode == "dhcp";

        networking.interfaces.${config.ojuny.network.interface} =
          lib.mkIf (config.ojuny.network.mode == "static")
            {
              ipv4.addresses = [
                {
                  address = config.ojuny.network.address;
                  prefixLength = config.ojuny.network.prefixLength;
                }
              ];
            };

        networking.defaultGateway = lib.mkIf (
          config.ojuny.network.mode == "static"
        ) config.ojuny.network.gateway;
        networking.nameservers = lib.mkIf (config.ojuny.network.mode == "static") config.ojuny.network.dns;
      };
    };
}
