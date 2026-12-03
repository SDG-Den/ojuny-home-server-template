{ ... }:

{
  flake.modules.nixos.system-nixconnect-backend =
    { config, lib, ... }:
    {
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

      config = lib.mkIf config.ojuny.nixconnect.enable {
        services.openssh = {
          enable = true;
          ports = [ config.ojuny.nixconnect.sshPort ];
          settings = {
            PermitRootLogin = "no";
            PasswordAuthentication = false;
          };
        };

        networking.firewall.allowedTCPPorts = [ config.ojuny.nixconnect.sshPort ];
      };
    };
}
