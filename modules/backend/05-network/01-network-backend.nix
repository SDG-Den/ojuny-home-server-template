{ ... }:

{
  flake.modules.nixos.system-networking-backend =
    { lib, ... }:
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

      options.ojuny.domain = lib.mkOption {
        type = lib.types.str;
        default = "lan";
        description = "Top-level local domain. Services are addressed as <subdomain>.<server-hostname>.<top-level-domain>.";
      };
    };
}
