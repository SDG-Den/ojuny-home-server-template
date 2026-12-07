/*
  @menu
  displayname = "Dashboard";
  icon = "view-grid-symbolic";
  order = 30;
  description = "Glance service dashboard and links";
  category = "02-Core";
*/

{ self, ... }:

{
  flake.modules.nixos.system-dashboard =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-dashboard-backend ];

      config = {
        # @option widget = "switch"; label = "Dashboard"; group = "Dashboard"; description = "Run the Glance service dashboard.";
        ojuny.dashboard.enable = true;

        # @option widget = "spin"; label = "Port"; group = "Dashboard"; min = 1; max = 65535; description = "Glance listener port.";
        ojuny.dashboard.port = 8082;

        # @option widget = "text"; label = "Subdomain"; group = "Dashboard"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.dashboard.hostName = "dashboard";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname for the dashboard. When empty, the internal vhost is LAN-only.";
        ojuny.dashboard.publicHost = null;

        # @option widget = "text"; label = "Title"; group = "Dashboard"; description = "Dashboard title.";
        ojuny.dashboard.title = "Ojuny Home Server";

        # @option widget = "switch"; label = "Open firewall"; group = "Dashboard"; description = "Open the dashboard port directly when the reverse proxy is disabled.";
        ojuny.dashboard.openFirewall = true;
      };
    };
}
