{ ... }:

{
  flake.modules.nixos.system-dashboard-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.dashboard;

      services = lib.filterAttrs (
        _: service: service.enable && service.dashboard.enable
      ) config.ojuny.services;

      groups = lib.groupBy (name: services.${name}.dashboard.category) (lib.attrNames services);

      urlFor =
        service:
        if config.ojuny.proxy.enable && service.expose == "proxy" then
          "http://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}"
        else
          "${service.protocol}://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}:${toString service.port}";

      checkUrlFor =
        service:
        if config.ojuny.proxy.enable && service.expose == "proxy" then
          "http://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}${service.health.path}"
        else
          "${service.protocol}://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}:${toString service.port}${service.health.path}";

      bookmarkGroups = lib.mapAttrsToList (
        category: names:
        {
          title = category;
          links = map (
            name:
            let
              service = services.${name};
            in
            {
              title = service.displayName;
              url = urlFor service;
            }
            // lib.optionalAttrs (service.description != "") {
              inherit (service) description;
            }
          ) names;
        }
      ) groups;

      monitorSites = map (
        name:
        let
          service = services.${name};
        in
        {
          title = service.displayName;
          url = urlFor service;
          check-url = checkUrlFor service;
          alt-status-codes = [
            301
            302
            307
            308
            401
            403
          ];
        }
      ) (lib.filter (name: services.${name}.health.enable) (lib.attrNames services));
    in
    {
      options.ojuny.dashboard = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run the Glance service dashboard.";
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
          description = "Optional public FQDN for the dashboard.";
        };

        title = lib.mkOption {
          type = lib.types.str;
          default = "Ojuny Home Server";
          description = "Dashboard title.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the dashboard port when the reverse proxy is disabled.";
        };
      };

      config = {
        services.glance = lib.mkIf cfg.enable {
          enable = true;
          openFirewall = cfg.openFirewall && !config.ojuny.proxy.enable;
          settings = {
            server = {
              host = if config.ojuny.proxy.enable then "127.0.0.1" else "0.0.0.0";
              port = cfg.port;
              proxied = config.ojuny.proxy.enable;
            };
            branding = {
              app-name = cfg.title;
              hide-footer = true;
            };
            theme = {
              contrast-multiplier = 1.1;
            };
            pages = [
              {
                name = "Home";
                hide-desktop-navigation = true;
                columns = [
                  {
                    size = "small";
                    widgets = [
                      { type = "clock"; }
                    ]
                    ++ lib.optional (monitorSites != [ ]) {
                      type = "monitor";
                      title = "Services";
                      style = "compact";
                      sites = monitorSites;
                    };
                  }
                  {
                    size = "full";
                    widgets = lib.optional (bookmarkGroups != [ ]) {
                      type = "bookmarks";
                      groups = bookmarkGroups;
                    };
                  }
                ];
              }
            ];
          };
        };

        ojuny.services.dashboard = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Dashboard";
          description = "Service dashboard";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          publicHost = cfg.publicHost;
          expose = "proxy";
          proxy.localOnly = cfg.publicHost == null;
          dashboard.enable = false;
          health.enable = false;
        };
      };
    };
}
