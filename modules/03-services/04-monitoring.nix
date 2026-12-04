/*
  @menu
  displayname = "Monitoring";
  icon = "utilities-system-monitor-symbolic";
  order = 40;
  description = "Glances and Uptime Kuma monitoring";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-monitoring =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-monitoring-backend ];

      config = {
        # @option widget = "switch"; label = "Enable monitoring"; group = "Monitoring";
        ojuny.monitoring.enable = false;

        # @option widget = "dropdown"; label = "Exposure"; group = "Monitoring"; choices = [ "direct" "proxy" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.monitoring.expose = "direct";

        # @option widget = "switch"; label = "Glances"; group = "Glances"; visibleWhen.path = "ojuny.monitoring.enable"; visibleWhen.equals = true;
        ojuny.monitoring.glances.enable = true;

        # @option widget = "spin"; label = "Glances port"; group = "Glances"; min = 1; max = 65535; visibleWhen.path = "ojuny.monitoring.glances.enable"; visibleWhen.equals = true;
        ojuny.monitoring.glances.port = 61208;

        # @option widget = "text"; label = "Glances subdomain"; group = "Glances"; visibleWhen.path = "ojuny.monitoring.glances.enable"; visibleWhen.equals = true; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.monitoring.glances.hostName = "monitoring";

        # @option widget = "switch"; label = "Uptime Kuma"; group = "Uptime Kuma"; visibleWhen.path = "ojuny.monitoring.enable"; visibleWhen.equals = true;
        ojuny.monitoring.uptimeKuma.enable = false;

        # @option widget = "spin"; label = "Uptime Kuma port"; group = "Uptime Kuma"; min = 1; max = 65535; visibleWhen.path = "ojuny.monitoring.uptimeKuma.enable"; visibleWhen.equals = true;
        ojuny.monitoring.uptimeKuma.port = 3001;

        # @option widget = "text"; label = "Uptime Kuma subdomain"; group = "Uptime Kuma"; visibleWhen.path = "ojuny.monitoring.uptimeKuma.enable"; visibleWhen.equals = true; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.monitoring.uptimeKuma.hostName = "uptime";
      };
    };
}
