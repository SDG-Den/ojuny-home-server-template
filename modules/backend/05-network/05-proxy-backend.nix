{ ... }:

{
  flake.modules.nixos.system-proxy-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.proxy;
      services = lib.filterAttrs (
        _: service:
        service.enable
        && service.expose == "proxy"
        && service.proxy.enable
        && (service.proxy.upstream != "" || service.port > 0)
      ) config.ojuny.services;

      upstream =
        service:
        if service.proxy.upstream != "" then
          service.proxy.upstream
        else
          "http://127.0.0.1:${toString service.port}";

      # localOnly protects the internal HTTP vhost. A service with a publicHost
      # is reachable through the public TLS vhost even when its internal vhost
      # stays LAN-only.
      proxyConfig =
        service: internal:
        if service.proxy.localOnly && internal then
          ''
            @ojuny_local remote_ip ${lib.concatStringsSep " " cfg.localCidrs}
            handle @ojuny_local {
              reverse_proxy ${upstream service}
            }
            respond 403
          ''
        else
          "reverse_proxy ${upstream service}";

      internalHost = service: "${service.hostName}.${config.networking.hostName}.${config.ojuny.domain}";

      internalVhosts = lib.mapAttrs' (
        _: service:
        lib.nameValuePair (internalHost service) {
          hostName = "http://${internalHost service}";
          listenAddresses = [ ":80" ];
          extraConfig = proxyConfig service true;
        }
      ) services;

      publicServices = lib.filterAttrs (
        _: service: service.publicHost != null && service.publicHost != ""
      ) services;

      publicVhosts = lib.mapAttrs' (
        _: service:
        lib.nameValuePair service.publicHost {
          hostName = if cfg.tls then service.publicHost else "http://${service.publicHost}";
          listenAddresses = [ (if cfg.tls then ":443" else ":80") ];
          extraConfig = proxyConfig service false;
        }
      ) publicServices;

      rootHost = "${config.networking.hostName}.${config.ojuny.domain}";

      rootRedirect = lib.optionalAttrs config.ojuny.dashboard.enable {
        "${rootHost}" = {
          hostName = "http://${rootHost}";
          listenAddresses = [ ":80" ];
          extraConfig = "redir http://${config.ojuny.dashboard.hostName}.${rootHost}";
        };
      };

      virtualHosts = internalVhosts // publicVhosts // rootRedirect;
    in
    {
      options.ojuny.proxy = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run Caddy and generate virtual hosts for enabled services.";
        };

        tls = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Serve services with a publicHost over HTTPS using Caddy automatic TLS.";
        };

        acmeEmail = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Email address for ACME certificate registration. Empty uses the Caddy default.";
        };

        localCidrs = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "127.0.0.0/8"
            "::1/128"
            "192.168.0.0/16"
            "10.0.0.0/8"
            "172.16.0.0/12"
            "fc00::/7"
            "fe80::/10"
          ];
          description = "Client networks allowed for services marked proxy.localOnly. Defaults to loopback, RFC1918 and private IPv6 ranges.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open HTTP and HTTPS in the firewall.";
        };
      };

      config = {
        services.caddy = lib.mkIf cfg.enable {
          enable = true;
          email = lib.mkIf (cfg.acmeEmail != "") cfg.acmeEmail;
          virtualHosts = virtualHosts;
        };

        networking.firewall = lib.mkIf (cfg.enable && cfg.openFirewall) {
          allowedTCPPorts = [
            80
            443
          ];
        };
      };
    };
}
