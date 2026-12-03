/*
  @menu
  displayname = "Network";
  icon = "network-wired-symbolic";
  order = 10;
  description = "Server addressing, interface and DNS resolvers";
  category = "05-Network";
*/

{ ... }:

{
  flake.modules.nixos.system-networking =
    { config, lib, ... }:
    {
      options.ojuny.network = {
        mode = lib.mkOption {
          type = lib.types.enum [
            "dhcp"
            "static"
          ];
          default = "dhcp";
          description = "Addressing mode.";
        };

        interface = lib.mkOption {
          type = lib.types.str;
          default = "eth0";
          description = "Primary network interface name.";
        };

        address = lib.mkOption {
          type = lib.types.str;
          default = "192.168.1.10";
          description = "Static IPv4 address.";
        };

        prefixLength = lib.mkOption {
          type = lib.types.int;
          default = 24;
          description = "Static IPv4 prefix length.";
        };

        gateway = lib.mkOption {
          type = lib.types.str;
          default = "192.168.1.1";
          description = "Static default gateway.";
        };

        dns = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "1.1.1.1"
            "8.8.8.8"
          ];
          description = "Static DNS servers.";
        };
      };

      config = {
        # @option widget = "dropdown"; label = "Addressing"; group = "Addressing"; choices = [ "dhcp" "static" ];
        ojuny.network.mode = "dhcp";

        # @option widget = "text"; label = "Interface"; group = "Addressing";
        ojuny.network.interface = "eth0";

        # @option widget = "text"; label = "IPv4 address"; group = "Static"; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static";
        ojuny.network.address = "192.168.1.10";

        # @option widget = "spin"; label = "Prefix length"; group = "Static"; min = 1; max = 32; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static";
        ojuny.network.prefixLength = 24;

        # @option widget = "text"; label = "Gateway"; group = "Static"; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static";
        ojuny.network.gateway = "192.168.1.1";

        # @option widget = "list"; label = "DNS servers"; itemLabel = "Server"; addLabel = "Add server"; group = "Static"; visibleWhen.path = "ojuny.network.mode"; visibleWhen.equals = "static";
        ojuny.network.dns = [
          "1.1.1.1"
          "8.8.8.8"
        ];

        networking.useDHCP = config.ojuny.network.mode == "dhcp";

        networking.interfaces.${config.ojuny.network.interface} = lib.mkIf (config.ojuny.network.mode == "static") {
          ipv4.addresses = [
            {
              address = config.ojuny.network.address;
              prefixLength = config.ojuny.network.prefixLength;
            }
          ];
        };

        networking.defaultGateway = lib.mkIf (config.ojuny.network.mode == "static") config.ojuny.network.gateway;
        networking.nameservers = lib.mkIf (config.ojuny.network.mode == "static") config.ojuny.network.dns;
      };
    };
}
