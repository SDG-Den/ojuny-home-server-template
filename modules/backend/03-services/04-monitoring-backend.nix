{ ... }:

{
  flake.modules.nixos.system-monitoring-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.monitoring;
      active = cfg.enable;
      glances = active && cfg.glances.enable;
      uptimeKuma = active && cfg.uptimeKuma.enable;
    in
    {
      options.ojuny.monitoring = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable monitoring services.";
        };

        expose = lib.mkOption {
          type = lib.types.enum [
            "direct"
            "proxy"
          ];
          default = "direct";
          description = "Expose monitoring through direct ports or the reverse proxy.";
        };

        glances = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Run Glances for host resource monitoring.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 61208;
            description = "Glances port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "monitoring";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };
        };

        uptimeKuma = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Run Uptime Kuma for service availability checks.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 3001;
            description = "Uptime Kuma port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "uptime";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };
        };
      };

      config = {
        assertions = [
          {
            assertion = !active || cfg.expose != "proxy" || config.ojuny.proxy.enable;
          message = "ojuny.monitoring.expose = \"proxy\" requires the reverse proxy to be enabled.";
        }
      ];

      services.glances = lib.mkIf glances {
        enable = true;
        port = cfg.glances.port;
        openFirewall = false;
      };

      services.uptime-kuma = lib.mkIf uptimeKuma {
        enable = true;
        settings = {
          PORT = toString cfg.uptimeKuma.port;
          HOST = if cfg.expose == "direct" then "0.0.0.0" else "127.0.0.1";
        };
      };

      ojuny.services.glances = lib.mkIf glances {
        enable = true;
        displayName = "Glances";
        description = "Host resource monitoring";
        port = cfg.glances.port;
        protocol = "http";
        hostName = cfg.glances.hostName;
        expose = cfg.expose;
        dashboard.category = "Monitoring";
      };

      ojuny.services.uptime-kuma = lib.mkIf uptimeKuma {
        enable = true;
        displayName = "Uptime Kuma";
        description = "Service availability monitoring";
        port = cfg.uptimeKuma.port;
        protocol = "http";
        hostName = cfg.uptimeKuma.hostName;
        expose = cfg.expose;
        dashboard.category = "Monitoring";
      };

      services.homepage-dashboard.widgets = lib.mkIf glances [
        {
          resources = {
            cpu = true;
            memory = true;
            disk = "/";
            uptime = true;
          };
        }
      ];
      };
    };
}
