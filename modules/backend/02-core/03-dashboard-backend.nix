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
        else
          "${service.protocol}://${config.networking.hostName}:${toString service.port}${service.health.path}";
    in
    {
      services.homepage-dashboard.services = lib.mapAttrsToList (
        category: names:
        {
          "${category}" = map (
            name:
            {
              "${services.${name}.displayName}" = {
                href = urlFor services.${name};
                description = services.${name}.description;
              } // lib.optionalAttrs (services.${name}.dashboard.icon != "") {
                icon = services.${name}.dashboard.icon;
              };
            }
          ) names;
        }
      ) groups;
    };
}
