/*
  @menu
  displayname = "Nix-connect";
  icon = "network-wired-symbolic";
  order = 50;
  description = "LAN device management, pairing and SSH access";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-nixconnect =
    { config, lib, ... }:
    {
      imports = [
        inputs.nix-connect.nixosModules.default
        self.modules.nixos.system-nixconnect-backend
      ];

      options.ojuny.nixconnect = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run nix-connect and its SSH access path.";
        };

        infoPort = lib.mkOption {
          type = lib.types.port;
          default = 5060;
          description = "Public, signed device information port.";
        };

        controlPort = lib.mkOption {
          type = lib.types.port;
          default = 5061;
          description = "mTLS control port for paired devices.";
        };

        sshPort = lib.mkOption {
          type = lib.types.port;
          default = 22;
          description = "SSH port used by nix-connect.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the nix-connect ports on the LAN.";
        };

        discovery = {
          auto = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Use the connected subnet for discovery.";
          };

          ranges = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Explicit discovery ranges when automatic mode is off.";
          };

          interval = lib.mkOption {
            type = lib.types.int;
            default = 60;
            description = "Seconds between discovery scans.";
          };
        };
      };

      config = {
        # @option widget = "switch"; label = "Enable nix-connect"; group = "Nix-connect";
        ojuny.nixconnect.enable = true;

        # @option widget = "spin"; label = "Information port"; group = "Nix-connect"; min = 1; max = 65535;
        ojuny.nixconnect.infoPort = 5060;

        # @option widget = "spin"; label = "Control port"; group = "Nix-connect"; min = 1; max = 65535;
        ojuny.nixconnect.controlPort = 5061;

        # @option widget = "spin"; label = "SSH port"; group = "Nix-connect"; min = 1; max = 65535;
        ojuny.nixconnect.sshPort = 22;

        # @option widget = "switch"; label = "Open firewall"; group = "Nix-connect";
        ojuny.nixconnect.openFirewall = true;

        # @option widget = "switch"; label = "Automatic discovery"; group = "Discovery";
        ojuny.nixconnect.discovery.auto = true;

        # @option widget = "list"; label = "Discovery ranges"; itemLabel = "CIDR"; addLabel = "Add range"; group = "Discovery"; visibleWhen.path = "ojuny.nixconnect.discovery.auto"; visibleWhen.equals = false;
        ojuny.nixconnect.discovery.ranges = [ ];

        # @option widget = "spin"; label = "Discovery interval"; group = "Discovery"; min = 1; max = 3600; unit = "s";
        ojuny.nixconnect.discovery.interval = 60;

        services.nix-connect = {
          enable = config.ojuny.nixconnect.enable;
          initialAccount = config.ojuny.primaryUser;
          infoPort = config.ojuny.nixconnect.infoPort;
          controlPort = config.ojuny.nixconnect.controlPort;
          sshPort = config.ojuny.nixconnect.sshPort;
          openFirewall = config.ojuny.nixconnect.openFirewall;
          discovery = {
            auto = config.ojuny.nixconnect.discovery.auto;
            ranges = config.ojuny.nixconnect.discovery.ranges;
            interval = config.ojuny.nixconnect.discovery.interval;
          };
        };
      };
    };
}
