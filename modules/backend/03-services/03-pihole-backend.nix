{ ... }:

{
  flake.modules.nixos.system-pihole-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.pihole;
      webBind = if cfg.expose == "proxy" then "127.0.0.1" else "0.0.0.0";
    in
    {
      options.ojuny.pihole = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Pi-hole as an internal DNS service.";
        };

        image = lib.mkOption {
          type = lib.types.str;
          default = "pihole/pihole:latest";
          description = "Pi-hole container image. Pin a tag for reproducibility.";
        };

        dnsPort = lib.mkOption {
          type = lib.types.port;
          default = 5335;
          description = "Internal Pi-hole DNS port. dnsmasq forwards here.";
        };

        webPort = lib.mkOption {
          type = lib.types.port;
          default = 8081;
          description = "Pi-hole web UI port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "pihole";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        expose = lib.mkOption {
          type = lib.types.enum [
            "direct"
            "proxy"
          ];
          default = "proxy";
          description = "Expose the Pi-hole web UI directly or through Caddy.";
        };

        dataDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/pihole";
          description = "Pi-hole state directory.";
        };

        passwordFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/pihole/pihole.env";
          description = "Environment file containing FTLCONF_webserver_api_password=... for the Pi-hole web UI. Print it with ojuny-pihole-password.";
        };

        generatePassword = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Generate the Pi-hole web password when the environment file is missing. Disable when you supply the file yourself.";
        };
      };

      config = {
        assertions = [
          {
            assertion = !cfg.enable || cfg.expose != "proxy" || config.ojuny.proxy.enable;
          message = "ojuny.pihole.expose = \"proxy\" requires the reverse proxy to be enabled.";
        }
      ];

      virtualisation.docker.enable = lib.mkIf cfg.enable true;
      virtualisation.oci-containers.backend = lib.mkIf cfg.enable "docker";

      virtualisation.oci-containers.containers.pihole = lib.mkIf cfg.enable {
        image = cfg.image;
        ports = [
          "127.0.0.1:${toString cfg.dnsPort}:53/tcp"
          "127.0.0.1:${toString cfg.dnsPort}:53/udp"
          "${webBind}:${toString cfg.webPort}:80/tcp"
        ];
        volumes = [
          "${cfg.dataDir}/etc-pihole:/etc/pihole"
          "${cfg.dataDir}/etc-dnsmasq.d:/etc/dnsmasq.d"
        ];
        environment = {
          TZ = config.time.timeZone;
          FTLCONF_dns_upstreams = lib.concatStringsSep ";" config.ojuny.dns.upstreams;
        };
        environmentFiles = [ cfg.passwordFile ];
      };

      systemd.tmpfiles.rules = lib.mkIf cfg.enable [
        "d ${cfg.dataDir} 0755 root root -"
        "d ${cfg.dataDir}/etc-pihole 0755 root root -"
        "d ${cfg.dataDir}/etc-dnsmasq.d 0755 root root -"
        "d ${builtins.dirOf cfg.passwordFile} 0700 root root -"
      ];

      systemd.services.pihole-secrets = lib.mkIf (cfg.enable && cfg.generatePassword) {
        description = "Generate the Pi-hole web password";
        wantedBy = [ "multi-user.target" ];
        before = [ "docker-pihole.service" ];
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
          file=${lib.escapeShellArg cfg.passwordFile}
          install -d -m 0700 "$(dirname "$file")"
          touch "$file"
          chmod 0600 "$file"
          if ! grep -q '^FTLCONF_webserver_api_password=' "$file"; then
            printf 'FTLCONF_webserver_api_password=%s\n' "$(openssl rand -hex 16)" >> "$file"
          fi
        '';
      };

      systemd.services.docker-pihole = lib.mkIf (cfg.enable && cfg.generatePassword) {
        requires = [ "pihole-secrets.service" ];
        after = [ "pihole-secrets.service" ];
      };

      systemd.services.ojuny-pihole-rotate-password = lib.mkIf (cfg.enable && cfg.generatePassword) {
        description = "Rotate the Pi-hole web password";
        path = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.openssl
          pkgs.systemd
        ];
        serviceConfig = {
          Type = "oneshot";
          UMask = "0077";
        };
        script = ''
          set -eu
          file=${lib.escapeShellArg cfg.passwordFile}
          tmp="$file.tmp"
          install -d -m 0700 "$(dirname "$file")"
          if [ -f "$file" ]; then
            grep -v -E '^FTLCONF_webserver_api_password=' "$file" > "$tmp" || true
          else
            : > "$tmp"
          fi
          printf 'FTLCONF_webserver_api_password=%s\n' "$(openssl rand -hex 16)" >> "$tmp"
          install -m 0600 "$tmp" "$file"
          rm -f "$tmp"
          systemctl restart docker-pihole.service
        '';
      };

      environment.systemPackages = lib.mkIf cfg.enable (
        [
          (pkgs.writeShellApplication {
            name = "ojuny-pihole-password";
            runtimeInputs = [ pkgs.gnused pkgs.sudo ];
            text = ''
              set -euo pipefail
              file=${lib.escapeShellArg cfg.passwordFile}
              if [ "$(id -u)" -ne 0 ]; then
                exec sudo sed -n 's/^FTLCONF_webserver_api_password=//p' "$file"
              fi
              exec sed -n 's/^FTLCONF_webserver_api_password=//p' "$file"
            '';
          })
        ]
        ++ lib.optional cfg.generatePassword (pkgs.writeShellScriptBin "ojuny-pihole-rotate-password" ''
          set -euo pipefail
          if [ "$(id -u)" -ne 0 ]; then
            exec sudo systemctl start ojuny-pihole-rotate-password.service
          fi
          exec systemctl start ojuny-pihole-rotate-password.service
        '')
      );

      ojuny.services.pihole = lib.mkIf cfg.enable {
        enable = true;
        displayName = "Pi-hole";
        description = "Internal ad-blocking DNS";
        port = cfg.webPort;
        protocol = "http";
        hostName = cfg.hostName;
        expose = cfg.expose;
        health.path = "/admin/";
        dashboard.category = "Network";
      };
      };
    };
}
