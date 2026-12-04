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
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-dashboard-backend ];

      config = {
        # @option widget = "switch"; label = "Dashboard"; group = "Dashboard"; description = "Run the Homepage service dashboard.";
        ojuny.dashboard.enable = true;

        # @option widget = "spin"; label = "Port"; group = "Dashboard"; min = 1; max = 65535; description = "Dashboard port.";
        ojuny.dashboard.port = 8082;

        # @option widget = "text"; label = "Subdomain"; group = "Dashboard"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.dashboard.hostName = "dashboard";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname, for example home.example.com. When set, the reverse proxy serves it with TLS.";
        ojuny.dashboard.publicHost = null;

        # @option widget = "text"; label = "Title"; group = "Dashboard"; description = "Dashboard title.";
        ojuny.dashboard.title = "Ojuny Home Server";

        # @option widget = "switch"; label = "Open firewall"; group = "Dashboard"; description = "Open the dashboard port directly. Disable when the reverse proxy is the only intended entry point.";
        ojuny.dashboard.openFirewall = true;

        services.homepage-dashboard = {
          enable = config.ojuny.dashboard.enable;
          listenPort = config.ojuny.dashboard.port;
          openFirewall = config.ojuny.dashboard.openFirewall;
          allowedHosts = "${config.ojuny.dashboard.hostName}.${config.networking.hostName}.${config.ojuny.domain},${config.networking.hostName}:${toString config.ojuny.dashboard.port},localhost:${toString config.ojuny.dashboard.port},127.0.0.1:${toString config.ojuny.dashboard.port}";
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
