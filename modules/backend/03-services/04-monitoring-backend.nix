{ ... }:

{
  flake.modules.nixos.system-monitoring-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.monitoring;
      active = cfg.enable;
      glances = active && cfg.glances.enable;
      prometheus = active && cfg.prometheus.enable;
      grafana = active && cfg.grafana.enable;

      healthServices = lib.filterAttrs (
        _: service: service.enable && service.expose == "proxy" && service.health.enable
      ) config.ojuny.services;

      vpnEnabled = (config.ojuny.vpn or { }).enable or false;

      healthUrl =
        service:
        "http://${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}${service.health.path}";

      healthTargets = lib.mapAttrsToList (_: service: healthUrl service) healthServices;

      serviceTargets = lib.optionals config.ojuny.proxy.enable healthTargets;

      # Row header, the service table, failed units and the host row, plus
      # the VPN panels when the portal is enabled.
      healthHeight = if vpnEnabled then 33 else 25;

      serviceTable = {
        type = "table";
        title = "Service status";
        gridPos = {
          x = 0;
          y = 1;
          w = 24;
          h = 8;
        };
        targets = [
          {
            expr = "probe_http_status_code{job=\"blackbox\"}";
            format = "table";
            instant = true;
            refId = "A";
          }
          {
            expr = "probe_success{job=\"blackbox\"}";
            format = "table";
            instant = true;
            refId = "B";
          }
        ];
        transformations = [
          {
            id = "joinByField";
            options = {
              byField = "instance";
              mode = "outer";
            };
          }
          {
            id = "organize";
            options = {
              excludeByName = {
                Time = true;
                "Time 1" = true;
                "Time 2" = true;
                __name__ = true;
                "__name__ 1" = true;
                "__name__ 2" = true;
                job = true;
                "job 1" = true;
                "job 2" = true;
              };
              renameByName = {
                instance = "Service";
                "Value #A" = "HTTP status";
                "Value #B" = "Up";
              };
            };
          }
        ];
        fieldConfig.overrides = [
          {
            matcher = {
              id = "byName";
              options = "Up";
            };
            properties = [
              {
                id = "mappings";
                value = [
                  {
                    type = "value";
                    options = {
                      "0" = {
                        text = "DOWN";
                        index = 0;
                        color = "red";
                      };
                      "1" = {
                        text = "UP";
                        index = 1;
                        color = "green";
                      };
                    };
                  }
                ];
              }
              {
                id = "custom.cellOptions";
                value = {
                  type = "color-background";
                  mode = "basic";
                };
              }
            ];
          }
          {
            matcher = {
              id = "byName";
              options = "HTTP status";
            };
            properties = [
              {
                id = "custom.cellOptions";
                value = {
                  type = "color-background";
                  mode = "basic";
                };
              }
              {
                id = "thresholds";
                value = {
                  mode = "absolute";
                  steps = [
                    {
                      color = "red";
                      value = null;
                    }
                    {
                      color = "green";
                      value = 200;
                    }
                    {
                      color = "orange";
                      value = 400;
                    }
                    {
                      color = "red";
                      value = 500;
                    }
                  ];
                };
              }
            ];
          }
        ];
      };

      healthPanels = [
        {
          type = "row";
          title = "Service health";
          gridPos = {
            x = 0;
            y = 0;
            w = 24;
            h = 1;
          };
        }
        serviceTable
        {
          type = "table";
          title = "Failed units";
          gridPos = {
            x = 0;
            y = 9;
            w = 24;
            h = 8;
          };
          targets = [
            {
              expr = "node_systemd_unit_state{state=\"failed\"} == 1";
              format = "table";
              instant = true;
              legendFormat = "{{name}}";
              refId = "A";
            }
          ];
          fieldConfig.defaults.unit = "none";
        }
            {
              type = "timeseries";
              title = "CPU";
              gridPos = {
                x = 0;
                y = 17;
                w = 6;
                h = 8;
              };
              targets = [
                {
                  expr = "100 - (avg(rate(node_cpu_seconds_total{mode=\"idle\"}[5m])) * 100)";
                  legendFormat = "CPU";
                  refId = "A";
                }
              ];
              fieldConfig.defaults.unit = "percent";
            }
            {
              type = "timeseries";
              title = "Memory";
              gridPos = {
                x = 6;
                y = 17;
                w = 6;
                h = 8;
              };
              targets = [
                {
                  expr = "(1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) * 100";
                  legendFormat = "Memory";
                  refId = "A";
                }
              ];
              fieldConfig.defaults.unit = "percent";
            }
            {
              type = "timeseries";
              title = "Disk (/)";
              gridPos = {
                x = 12;
                y = 17;
                w = 6;
                h = 8;
              };
              targets = [
                {
                  expr = "100 - (node_filesystem_avail_bytes{mountpoint=\"/\"} / node_filesystem_size_bytes{mountpoint=\"/\"} * 100)";
                  legendFormat = "Disk";
                  refId = "A";
                }
              ];
              fieldConfig.defaults.unit = "percent";
            }
            {
              type = "timeseries";
              title = "Network";
              gridPos = {
                x = 18;
                y = 17;
                w = 6;
                h = 8;
              };
              targets = [
                {
                  expr = "rate(node_network_receive_bytes_total{device=~\"eth0|wg0\"}[5m])";
                  legendFormat = "rx {{device}}";
                  refId = "A";
                }
                {
                  expr = "rate(node_network_transmit_bytes_total{device=~\"eth0|wg0\"}[5m])";
                  legendFormat = "tx {{device}}";
                  refId = "B";
                }
              ];
              fieldConfig.defaults.unit = "Bps";
            }
          ]
          ++ lib.optionals vpnEnabled [
            {
              type = "stat";
              title = "VPN peers up";
              gridPos = {
                x = 0;
                y = 25;
                w = 6;
                h = 8;
              };
              targets = [
                {
                  expr = "sum(wireguard_peer_up)";
                  refId = "A";
                }
              ];
              options = {
                reduceOptions.calcs = [ "lastNotNull" ];
                colorMode = "value";
                graphMode = "none";
                textMode = "value";
              };
              fieldConfig.defaults.unit = "none";
            }
            {
              type = "timeseries";
              title = "VPN traffic";
              gridPos = {
                x = 6;
                y = 25;
                w = 18;
                h = 8;
              };
              targets = [
                {
                  expr = "rate(wireguard_interface_received_bytes_total[5m])";
                  legendFormat = "rx {{interface}}";
                  refId = "A";
                }
                {
                  expr = "rate(wireguard_interface_sent_bytes_total[5m])";
                  legendFormat = "tx {{interface}}";
                  refId = "B";
                }
              ];
              fieldConfig.defaults.unit = "Bps";
            }
          ];

      blackboxConfig = pkgs.writeText "ojuny-blackbox.yml" ''
        modules:
          http_2xx:
            prober: http
            timeout: 5s
            http:
              preferred_ip_protocol: ip4
      '';

      dashboardScale = builtins.div 24 cfg.dashboard.columns;

      toGrafanaPanel = _name: card: {
        type = card.type;
        title = card.title;
        gridPos = {
          x = card.col * dashboardScale;
          y = card.row * 4 + healthHeight;
          w = card.w * dashboardScale;
          h = card.h * 4;
        };
        targets = [
          {
            expr = card.query;
            legendFormat = card.legend;
          }
        ];
        fieldConfig.defaults.unit = card.unit;
      };

      grafanaDashboard = pkgs.writeTextDir "ojuny-overview.json" (builtins.toJSON {
        title = "Ojuny Home Server";
        uid = "ojuny-overview";
        schemaVersion = 39;
        version = 1;
        refresh = "30s";
        time = {
          from = "now-6h";
          to = "now";
        };
        panels = healthPanels ++ lib.mapAttrsToList toGrafanaPanel cfg.dashboard.cards;
      });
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
          description = "Expose Glances through direct ports or the reverse proxy.";
        };

        glances = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Run Glances for a lightweight host overview.";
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

        prometheus = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Run Prometheus for host and service metrics.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 9090;
            description = "Prometheus listener port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "prometheus";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };

          publicHost = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Optional public FQDN. The proxy still restricts access to ojuny.proxy.localCidrs.";
          };
        };

        grafana = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Run Grafana with the Prometheus datasource.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 3002;
            description = "Grafana listener port. The default avoids Hydra on 3000.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "grafana";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };

          publicHost = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Optional public FQDN. The proxy still restricts access to ojuny.proxy.localCidrs.";
          };

          adminPasswordFile = lib.mkOption {
            type = lib.types.str;
            default = "/var/lib/ojuny/grafana/admin.env";
            description = "File containing GF_SECURITY_ADMIN_PASSWORD and GF_SECURITY_SECRET_KEY. Print or change the password with ojuny-server.";
          };
        };

        retention = lib.mkOption {
          type = lib.types.str;
          default = "30d";
          description = "Prometheus retention time, for example 30d.";
        };

        scrapeInterval = lib.mkOption {
          type = lib.types.str;
          default = "30s";
          description = "Prometheus scrape interval.";
        };

        dashboard = {
          columns = lib.mkOption {
            type = lib.types.ints.positive;
            default = 6;
            description = "Grid columns for the Grafana layout. Must divide 24.";
          };

          cards = lib.mkOption {
            type = lib.types.attrsOf (
              lib.types.submodule (
                { name, ... }:
                {
                  options = {
                    title = lib.mkOption {
                      type = lib.types.str;
                      default = name;
                      description = "Panel title.";
                    };
                    type = lib.mkOption {
                      type = lib.types.enum [
                        "stat"
                        "timeseries"
                        "gauge"
                        "table"
                      ];
                      default = "timeseries";
                      description = "Grafana panel type.";
                    };
                    query = lib.mkOption {
                      type = lib.types.str;
                      default = "";
                      description = "PromQL query.";
                    };
                    unit = lib.mkOption {
                      type = lib.types.str;
                      default = "short";
                      description = "Grafana field unit.";
                    };
                    legend = lib.mkOption {
                      type = lib.types.str;
                      default = "";
                      description = "Grafana legend format.";
                    };
                    col = lib.mkOption {
                      type = lib.types.int;
                      default = 0;
                      description = "Grid column.";
                    };
                    row = lib.mkOption {
                      type = lib.types.int;
                      default = 0;
                      description = "Grid row.";
                    };
                    w = lib.mkOption {
                      type = lib.types.int;
                      default = 2;
                      description = "Grid width.";
                    };
                    h = lib.mkOption {
                      type = lib.types.int;
                      default = 2;
                      description = "Grid height.";
                    };
                  };
                }
              )
            );
            default = { };
            description = "Grafana dashboard cards. Use the grid editor to arrange them.";
          };
        };
      };

      config = {
        assertions = [
          {
            assertion = !active || cfg.expose != "proxy" || config.ojuny.proxy.enable;
            message = "ojuny.monitoring.expose = \"proxy\" requires the reverse proxy to be enabled.";
          }
          {
            assertion = 24 - (builtins.div 24 cfg.dashboard.columns) * cfg.dashboard.columns == 0;
            message = "ojuny.monitoring.dashboard.columns must divide 24.";
          }
        ];

        services.glances = lib.mkIf glances {
          enable = true;
          port = cfg.glances.port;
          openFirewall = false;
        };

        services.prometheus = lib.mkIf prometheus {
          enable = true;
          port = cfg.prometheus.port;
          listenAddress = "127.0.0.1";
          retentionTime = cfg.retention;
          globalConfig.scrape_interval = cfg.scrapeInterval;
          scrapeConfigs = [
            {
              job_name = "prometheus";
              static_configs = [
                {
                  targets = [ "127.0.0.1:${toString cfg.prometheus.port}" ];
                }
              ];
            }
            {
              job_name = "node";
              static_configs = [
                {
                  targets = [ "127.0.0.1:${toString config.services.prometheus.exporters.node.port}" ];
                }
              ];
            }
            {
              job_name = "blackbox";
              metrics_path = "/probe";
              params.module = [ "http_2xx" ];
              static_configs = [
                {
                  targets = serviceTargets;
                }
              ];
              relabel_configs = [
                {
                  source_labels = [ "__address__" ];
                  target_label = "__param_target";
                }
                {
                  source_labels = [ "__param_target" ];
                  target_label = "instance";
                }
                {
                  target_label = "__address__";
                  replacement = "127.0.0.1:${toString config.services.prometheus.exporters.blackbox.port}";
                }
              ];
            }
          ]
          ++ lib.optional vpnEnabled {
            job_name = "wg-portal";
            static_configs = [
              {
                targets = [ "127.0.0.1:8788" ];
              }
            ];
          };
          exporters.node = {
            enable = true;
            port = 9101;
            openFirewall = false;
            enabledCollectors = [ "systemd" ];
          };
          exporters.blackbox = {
            enable = true;
            port = 9116;
            openFirewall = false;
            configFile = blackboxConfig;
          };
        };

        services.grafana = lib.mkIf grafana {
          enable = true;
          dataDir = "/var/lib/grafana";
          settings = {
            server = {
              http_addr = "127.0.0.1";
              http_port = cfg.grafana.port;
              root_url = lib.mkIf config.ojuny.proxy.enable (
                if cfg.grafana.publicHost != null then
                  "${if config.ojuny.proxy.tls then "https" else "http"}://${cfg.grafana.publicHost}"
                else
                  "http://${cfg.grafana.hostName}.${config.networking.hostName}.${config.ojuny.domain}"
              );
            };
            security = {
              admin_password = "$__env{GF_SECURITY_ADMIN_PASSWORD}";
              secret_key = "$__env{GF_SECURITY_SECRET_KEY}";
            };
            "auth.ldap" = {
              enabled = true;
              config_file = "${config.ojuny.ldap.stateDir}/grafana-ldap.toml";
              allow_sign_up = true;
            };
          };
          provision = {
            datasources.settings.datasources = [
              {
                name = "Prometheus";
                type = "prometheus";
                access = "proxy";
                url = "http://127.0.0.1:${toString cfg.prometheus.port}";
                isDefault = true;
              }
            ];
            dashboards.settings.providers = [
              {
                name = "Ojuny";
                options.path = grafanaDashboard;
              }
            ];
          };
        };

        systemd.services.grafana = lib.mkIf grafana {
          serviceConfig.EnvironmentFile = [ cfg.grafana.adminPasswordFile ];
          requires = [ "ojuny-ldap-secrets.service" ];
          after = [
            "ojuny-ldap-secrets.service"
            "openldap.service"
          ];
          # Grafana reads the LDAP config only at startup, so restart it when
          # the generated file changes on a rebuild.
          restartTriggers = [ "${config.ojuny.ldap.stateDir}/grafana-ldap.toml" ];
        };

        systemd.services.ojuny-grafana-secrets = lib.mkIf grafana {
          description = "Generate the Grafana admin password and secret key";
          wantedBy = [ "multi-user.target" ];
          before = [ "grafana.service" ];
          path = [
            pkgs.coreutils
            pkgs.gnugrep
            pkgs.openssl
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            UMask = "0077";
          };
          script = ''
            set -eu
            file=${lib.escapeShellArg cfg.grafana.adminPasswordFile}
            install -d -m 0700 "$(dirname "$file")"
            touch "$file"
            chmod 0600 "$file"
            if ! grep -q '^GF_SECURITY_ADMIN_PASSWORD=' "$file"; then
              printf 'GF_SECURITY_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 16)" >> "$file"
            fi
            if ! grep -q '^GF_SECURITY_SECRET_KEY=' "$file"; then
              printf 'GF_SECURITY_SECRET_KEY=%s\n' "$(openssl rand -hex 32)" >> "$file"
            fi
          '';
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

        ojuny.services.prometheus = lib.mkIf prometheus {
          enable = true;
          displayName = "Prometheus";
          description = "Metrics and alert rules";
          port = cfg.prometheus.port;
          protocol = "http";
          hostName = cfg.prometheus.hostName;
          publicHost = cfg.prometheus.publicHost;
          expose = "proxy";
          proxy.localOnly = true;
          dashboard.category = "Monitoring";
        };

        ojuny.services.grafana = lib.mkIf grafana {
          enable = true;
          displayName = "Grafana";
          description = "Dashboards and alerting";
          port = cfg.grafana.port;
          protocol = "http";
          hostName = cfg.grafana.hostName;
          publicHost = cfg.grafana.publicHost;
          expose = "proxy";
          proxy.localOnly = true;
          dashboard.category = "Monitoring";
        };
      };
    };
}
