/*
  @menu
  displayname = "Dashboard";
  icon = "view-grid-symbolic";
  order = 30;
  description = "Homepage dashboard and service links";
  category = "02-Core";
*/

{ self, ... }:

{
  flake.modules.nixos.system-dashboard =
    { config, lib, ... }:
    {
      imports = [ self.modules.nixos.system-dashboard-backend ];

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
        # @option widget = "switch"; label = "Dashboard"; group = "Dashboard";
        ojuny.dashboard.enable = true;

        # @option widget = "spin"; label = "Port"; group = "Dashboard"; min = 1; max = 65535;
        ojuny.dashboard.port = 8082;

        # @option widget = "text"; label = "Title"; group = "Dashboard";
        ojuny.dashboard.title = "Ojuny Home Server";

        # @option widget = "switch"; label = "Open firewall"; group = "Dashboard";
        ojuny.dashboard.openFirewall = true;

        services.homepage-dashboard = {
          enable = config.ojuny.dashboard.enable;
          listenPort = config.ojuny.dashboard.port;
          openFirewall = config.ojuny.dashboard.openFirewall;
          allowedHosts = "${config.networking.hostName}:${toString config.ojuny.dashboard.port},localhost:${toString config.ojuny.dashboard.port},127.0.0.1:${toString config.ojuny.dashboard.port}";
          settings = {
            title = config.ojuny.dashboard.title;
            theme = "dark";
            color = "slate";
            headerStyle = "boxed";
            layout = {
              Services = {
                style = "row";
                columns = 4;
              };
            };
          };
        };
      };
    };
}
