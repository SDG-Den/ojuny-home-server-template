{ ... }:

{
  flake.modules.nixos.system-nixconnect-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.nixconnect;
      serverPublicHost =
        if cfg.server.publicHost != ""
        then cfg.server.publicHost
        else if (config.ojuny.vpn.externalHost or "") != ""
        then config.ojuny.vpn.externalHost
        else config.ojuny.network.address or "";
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

        server = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Host the nix-connect private management VPN and server directory.";
          };

          vpnPort = lib.mkOption {
            type = lib.types.port;
            default = 51821;
            description = "WireGuard UDP port for the nix-connect server VPN. Kept separate from the WireGuard page default 51820.";
          };

          publicHost = lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "Public hostname or IP clients connect to. Empty uses the WireGuard page external endpoint, then the server address.";
          };

          cidr = lib.mkOption {
            type = lib.types.str;
            default = "10.250.0.0/24";
            description = "Private IPv4 overlay CIDR for the nix-connect server VPN.";
          };

          directoryPort = lib.mkOption {
            type = lib.types.port;
            default = 5062;
            description = "VPN-only signed server directory port.";
          };

          interface = lib.mkOption {
            type = lib.types.str;
            default = "nixconnect0";
            description = "WireGuard interface name for the nix-connect server VPN.";
          };

          web = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Serve the reduced nix-connect server web UI behind the reverse proxy with local PAM login.";
            };

            port = lib.mkOption {
              type = lib.types.port;
              default = 8790;
              description = "Loopback HTTP port for the nix-connect server web UI. Avoids the CVE panel port 8789 and wg-portal statistics port 8788.";
            };

            hostName = lib.mkOption {
              type = lib.types.str;
              default = "nixconnect";
              description = "Subdomain label for the internal nix-connect server web UI FQDN.";
            };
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

        services.nix-connect.server = lib.mkIf cfg.server.enable {
          enable = true;
          directoryPort = cfg.server.directoryPort;
          vpn = {
            port = cfg.server.vpnPort;
            publicHost = serverPublicHost;
            cidr = cfg.server.cidr;
            interface = cfg.server.interface;
          };
          web = {
            enable = cfg.server.web.enable;
            listen = "127.0.0.1:${toString cfg.server.web.port}";
            auth = "pam";
            pamService = config.services.nix-connect.pamService;
          };
        };

        ojuny.services.nixconnect = lib.mkIf (cfg.server.enable && cfg.server.web.enable) {
          enable = true;
          displayName = "Nix-connect server";
          description = "nix-connect server VPN and device management";
          port = cfg.server.web.port;
          protocol = "http";
          hostName = cfg.server.web.hostName;
          expose = "proxy";
          proxy.enable = true;
          proxy.localOnly = true;
          dns.enable = true;
          dashboard = {
            enable = true;
            category = "System";
            icon = "network-wired-symbolic";
          };
          health = {
            enable = true;
            path = "/login";
          };
        };
      };
    };
}
