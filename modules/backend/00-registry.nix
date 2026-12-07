{ ... }:

{
  flake.modules.nixos.system-services-registry =
    { lib, ... }:
    {
      options.ojuny.services = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule (
            { name, ... }:
            {
              options = {
                enable = lib.mkEnableOption name;

                displayName = lib.mkOption {
                  type = lib.types.str;
                  default = name;
                  description = "Name shown on the dashboard.";
                };

                description = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Dashboard description.";
                };

                port = lib.mkOption {
                  type = lib.types.port;
                  default = 0;
                  description = "Service port. Zero means no direct HTTP link.";
                };

                protocol = lib.mkOption {
                  type = lib.types.enum [
                    "http"
                    "https"
                    "tcp"
                    "udp"
                  ];
                  default = "http";
                  description = "Protocol used for links and firewall hints.";
                };

                hostName = lib.mkOption {
                  type = lib.types.str;
                  default = name;
                  description = "DNS label, without the server hostname and domain.";
                };

                publicHost = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Optional public FQDN served by the reverse proxy with TLS. Leave null for internal-only access.";
                };

                expose = lib.mkOption {
                  type = lib.types.enum [
                    "proxy"
                    "direct"
                    "vpn-only"
                    "local"
                  ];
                  default = "direct";
                  description = "How clients reach the service.";
                };

                proxy = {
                  enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Generate a reverse-proxy virtual host when the proxy is enabled.";
                  };

                  localOnly = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Only allow LAN clients through the internal reverse-proxy vhost. Non-LAN clients receive 403. A publicHost vhost is still served for clients that can reach it. Set to false for an internal vhost that must be reachable outside the LAN.";
                  };

                  upstream = lib.mkOption {
                    type = lib.types.str;
                    default = "";
                    description = "Proxy upstream. Empty uses http://127.0.0.1:<port>.";
                  };

                  websockets = lib.mkOption {
                    type = lib.types.bool;
                    default = false;
                    description = "Enable websocket upgrades in the reverse proxy.";
                  };
                };

                dns = {
                  enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Generate a local DNS record when DNS is enabled.";
                  };
                };

                dashboard = {
                  enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Show the service on the dashboard.";
                  };

                  category = lib.mkOption {
                    type = lib.types.str;
                    default = "Services";
                    description = "Dashboard group.";
                  };

                  icon = lib.mkOption {
                    type = lib.types.str;
                    default = "";
                    description = "Optional dashboard icon or image path.";
                  };
                };

                health = {
                  enable = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                    description = "Enable the dashboard health check.";
                  };

                  path = lib.mkOption {
                    type = lib.types.str;
                    default = "/";
                    description = "Path used for the health check.";
                  };
                };

                backup = {
                  enable = lib.mkOption {
                    type = lib.types.bool;
                    default = false;
                    description = "Include the service in server backups.";
                  };
                };
              };
            }
          )
        );
        default = { };
        description = "Services exposed by this server. Backends derive firewall, DNS, proxy, dashboard and backup entries from this registry.";
      };
    };
}
