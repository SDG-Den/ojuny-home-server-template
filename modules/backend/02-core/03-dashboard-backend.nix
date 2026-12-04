{ ... }:

{
  flake.modules.nixos.system-dashboard-backend =
    { config, lib, ... }:
    let
      services = lib.filterAttrs (
        _: service: service.enable && service.dashboard.enable
      ) config.ojuny.services;

      groups = lib.groupBy (name: services.${name}.dashboard.category) (lib.attrNames services);

      urlFor =
        service:
        if service.port == 0 then
          ""
        else if service.publicHost != null && service.publicHost != "" then
          "${if config.ojuny.proxy.tls then "https" else "http"}://${service.publicHost}${service.health.path}"
        else if config.ojuny.proxy.enable && service.expose == "proxy" then
          "http://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}${service.health.path}"
        else
          "${service.protocol}://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}:${toString service.port}${service.health.path}";
    in
    {
      options.ojuny.dashboard = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run the Homepage dashboard.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8082;
          description = "Dashboard port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "dashboard";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for the dashboard. When set, the reverse proxy serves it with TLS.";
        };

        title = lib.mkOption {
          type = lib.types.str;
          default = "Ojuny Home Server";
          description = "Dashboard title.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the dashboard port in the firewall.";
        };
      };

      config = {
        ojuny.services.dashboard = lib.mkIf config.ojuny.dashboard.enable {
          enable = true;
          displayName = "Dashboard";
          description = "Service dashboard";
          port = config.ojuny.dashboard.port;
          protocol = "http";
          hostName = config.ojuny.dashboard.hostName;
          publicHost = config.ojuny.dashboard.publicHost;
          expose = "proxy";
          proxy.enable = true;
          dns.enable = true;
          dashboard.enable = false;
          health = {
            enable = true;
            path = "/";
          };
        };

        services.homepage-dashboard.services = lib.mapAttrsToList (
        category: names:
        {
          "${category}" = map (
            name:
            let
              service = services.${name};
              url = urlFor service;
            in
            {
              "${service.displayName}" = {
                href = url;
                description = service.description;
              } // lib.optionalAttrs (service.dashboard.icon != "") {
                icon = service.dashboard.icon;
              } // lib.optionalAttrs (service.health.enable && url != "") {
                widget = {
                  type = "ping";
                  inherit url;
                };
              };
            }
          ) names;
        }
        ) groups;
      };
    };
}
