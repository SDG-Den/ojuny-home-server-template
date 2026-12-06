/*
  @menu
  displayname = "Monitoring";
  icon = "utilities-system-monitor-symbolic";
  order = 40;
  description = "Glances, Prometheus and Grafana";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-monitoring =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-monitoring-backend ];

      config = {
        # @option widget = "switch"; label = "Enable monitoring"; group = "Monitoring"; description = "Run the monitoring services.";
        ojuny.monitoring.enable = false;

        # @option widget = "dropdown"; label = "Glances exposure"; group = "Glances"; choices = [ "direct" "proxy" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.monitoring.expose = "direct";

        # @option widget = "switch"; label = "Glances"; group = "Glances"; visibleWhen.path = "ojuny.monitoring.enable"; visibleWhen.equals = true; description = "Run Glances for a lightweight host overview.";
        ojuny.monitoring.glances.enable = true;

        # @option widget = "spin"; label = "Glances port"; group = "Glances"; min = 1; max = 65535; visibleWhen.path = "ojuny.monitoring.glances.enable"; visibleWhen.equals = true; description = "Glances web port.";
        ojuny.monitoring.glances.port = 61208;

        # @option widget = "text"; label = "Glances subdomain"; group = "Glances"; visibleWhen.path = "ojuny.monitoring.glances.enable"; visibleWhen.equals = true; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.monitoring.glances.hostName = "monitoring";

        # @option widget = "switch"; label = "Prometheus"; group = "Prometheus"; visibleWhen.path = "ojuny.monitoring.enable"; visibleWhen.equals = true; description = "Collect host and service metrics.";
        ojuny.monitoring.prometheus.enable = true;

        # @option widget = "spin"; label = "Prometheus port"; group = "Prometheus"; min = 1; max = 65535; visibleWhen.path = "ojuny.monitoring.prometheus.enable"; visibleWhen.equals = true; description = "Prometheus listener port.";
        ojuny.monitoring.prometheus.port = 9090;

        # @option widget = "text"; label = "Prometheus subdomain"; group = "Prometheus"; visibleWhen.path = "ojuny.monitoring.prometheus.enable"; visibleWhen.equals = true; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.monitoring.prometheus.hostName = "prometheus";

        # @option widget = "text"; label = "Prometheus public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname. The proxy still restricts access to ojuny.proxy.localCidrs.";
        ojuny.monitoring.prometheus.publicHost = null;

        # @option widget = "switch"; label = "Grafana"; group = "Grafana"; visibleWhen.path = "ojuny.monitoring.enable"; visibleWhen.equals = true; description = "Run Grafana with the Prometheus datasource.";
        ojuny.monitoring.grafana.enable = true;

        # @option widget = "spin"; label = "Grafana port"; group = "Grafana"; min = 1; max = 65535; visibleWhen.path = "ojuny.monitoring.grafana.enable"; visibleWhen.equals = true; description = "Grafana listener port. The default avoids Hydra on 3000.";
        ojuny.monitoring.grafana.port = 3002;

        # @option widget = "text"; label = "Grafana subdomain"; group = "Grafana"; visibleWhen.path = "ojuny.monitoring.grafana.enable"; visibleWhen.equals = true; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.monitoring.grafana.hostName = "grafana";

        # @option widget = "text"; label = "Grafana public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname. The proxy still restricts access to ojuny.proxy.localCidrs.";
        ojuny.monitoring.grafana.publicHost = null;

        # @option widget = "text"; label = "Grafana password file"; group = "Grafana"; advanced = true; description = "File containing GF_SECURITY_ADMIN_PASSWORD and GF_SECURITY_SECRET_KEY. Print or change the password with ojuny-server.";
        ojuny.monitoring.grafana.adminPasswordFile = "/var/lib/ojuny/grafana/admin.env";

        # @option widget = "text"; label = "Retention"; group = "Prometheus"; description = "Prometheus retention time, for example 30d.";
        ojuny.monitoring.retention = "30d";

        # @option widget = "dropdown"; label = "Scrape interval"; group = "Prometheus"; choices = [ "15s" "30s" "60s" ]; description = "Prometheus scrape interval.";
        ojuny.monitoring.scrapeInterval = "30s";

        # @option widget = "grid-configuration"; label = "Grafana layout"; group = "Grafana"; description = "Arrange PromQL panels for the generated Grafana dashboard.";
        ojuny.monitoring.dashboard = {
          columns = 6;
        };
      };
    };
}
