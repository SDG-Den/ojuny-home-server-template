{ ... }:

{
  flake.modules.nixos.system-nixconnect-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.nixconnect;
    in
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

        remote = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Enable remote in and screen casting with Sunshine and Moonlight.";
          };

          clipboard = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Sync UTF-8 text for remote-in sessions.";
          };

          autoAcceptCast = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Start incoming Moonlight casts without a local approval prompt.";
          };

          idleTimeout = lib.mkOption {
            type = lib.types.int;
            default = 120;
            description = "Seconds without a connected client before a Sunshine session stops.";
          };

          capture = lib.mkOption {
            type = lib.types.enum [ "kms" "auto" "wlr" "portal" ];
            default = "kms";
            description = "Sunshine capture backend.";
          };

          output = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "Optional Sunshine output name. Empty selects the only connected output automatically and opens wlr-chooser when multiple outputs are connected.";
          };
        };

      };

      config = lib.mkIf cfg.enable {
        services.openssh = {
          enable = true;
          ports = [ cfg.sshPort ];
          settings = {
            PermitRootLogin = "no";
            PasswordAuthentication = false;
          };
        };

        networking.firewall.allowedTCPPorts = [ cfg.sshPort ];
      };
    };
}
