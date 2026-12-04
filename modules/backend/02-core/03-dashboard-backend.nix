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
        else if config.ojuny.proxy.enable && service.expose == "proxy" then
          "http://${service.hostName}.${config.ojuny.proxy.domain}${service.health.path}"
        else
          "${service.protocol}://${service.hostName}.${config.ojuny.dns.domain}:${toString service.port}${service.health.path}";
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
