/*
  @menu
  displayname = "Firewall";
  icon = "security-high-symbolic";
  order = 20;
  description = "Firewall state and extra ports";
  category = "05-Network";
*/

{ ... }:

{
  flake.modules.nixos.system-firewall =
    { config, lib, ... }:
    {
      options.ojuny.firewall = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable the NixOS firewall.";
        };

        trustedInterfaces = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Interfaces that bypass the firewall.";
        };

        extraTCPPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Additional TCP ports to open.";
        };

        extraUDPPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Additional UDP ports to open.";
        };
      };

      config = {
        # @option widget = "switch"; label = "Firewall"; group = "Firewall";
        ojuny.firewall.enable = true;

        # @option widget = "list"; label = "Trusted interfaces"; itemLabel = "Interface"; addLabel = "Add interface"; group = "Firewall";
        ojuny.firewall.trustedInterfaces = [ ];

        # @option widget = "list"; label = "Extra TCP ports"; itemLabel = "Port"; addLabel = "Add port"; group = "Extra ports";
        ojuny.firewall.extraTCPPorts = [ ];

        # @option widget = "list"; label = "Extra UDP ports"; itemLabel = "Port"; addLabel = "Add port"; group = "Extra ports";
        ojuny.firewall.extraUDPPorts = [ ];

        networking.firewall = {
          enable = config.ojuny.firewall.enable;
          trustedInterfaces = config.ojuny.firewall.trustedInterfaces;
          allowedTCPPorts = config.ojuny.firewall.extraTCPPorts;
          allowedUDPPorts = config.ojuny.firewall.extraUDPPorts;
        };
      };
    };
}
