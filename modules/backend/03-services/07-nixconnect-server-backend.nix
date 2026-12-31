{ ... }:

{
  flake.modules.nixos.system-nixconnect-server-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.nixconnect;
      server = cfg.server;
      serverPublicHost =
        if server.publicHost != ""
        then server.publicHost
        else if (config.ojuny.vpn.externalHost or "") != ""
        then config.ojuny.vpn.externalHost
        else config.ojuny.network.address or "";
    in
    {
      options.ojuny.nixconnect.server = {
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

      config = lib.mkIf cfg.enable {
        services.nix-connect.server = lib.mkIf server.enable {
          enable = true;
          directoryPort = server.directoryPort;
          vpn = {
            port = server.vpnPort;
            publicHost = serverPublicHost;
            cidr = server.cidr;
            interface = server.interface;
          };
          web = {
            enable = server.web.enable;
            listen = "0.0.0.0:${toString server.web.port}";
            auth = "pam";
            pamService = config.services.nix-connect.pamService;
          };
        };

        networking.firewall.interfaces.${config.ojuny.network.interface}.allowedTCPPorts =
          lib.optional (server.enable && server.web.enable) server.web.port;

        ojuny.services.nixconnect = lib.mkIf (server.enable && server.web.enable) {
          enable = true;
          displayName = "Nix-connect server";
          description = "nix-connect server VPN and device management";
          port = server.web.port;
          protocol = "http";
          hostName = server.web.hostName;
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
