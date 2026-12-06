{ ... }:

{
  flake.modules.nixos.system-office-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.office;
      owncloud = config.ojuny.owncloud;
      secretsFile =
        if owncloud.secretsFile != "" then
          owncloud.secretsFile
        else
          "${owncloud.stateDir}/secrets/ocis.env";
      serviceDomain = "${config.networking.hostName}.${config.ojuny.domain}";
      ocisUrl = config.services.ocis.url;
      ocisConfigDir =
        if owncloud.configDir != null then owncloud.configDir else "${owncloud.stateDir}/config";
      collaboraUrl = "http://${cfg.collaboraHostName}.${serviceDomain}";
      wopiUrl = "http://${cfg.wopiHostName}.${serviceDomain}";
      csp = ''
        directives:
          child-src:
            - "'self'"
          connect-src:
            - "'self'"
            - "'blob:'"
            - "${ocisUrl}"
            - "${collaboraUrl}"
            - "${wopiUrl}"
          default-src:
            - "'none'"
          font-src:
            - "'self'"
            - "'data:'"
          frame-ancestors:
            - "'self'"
          frame-src:
            - "'self'"
            - "'blob:'"
            - "${collaboraUrl}"
          img-src:
            - "'self'"
            - "'data:'"
            - "'blob:'"
          manifest-src:
            - "'self'"
          media-src:
            - "'self'"
          object-src:
            - "'self'"
            - "'blob:'"
          script-src:
            - "'self'"
            - "'unsafe-inline'"
          style-src:
            - "'self'"
            - "'unsafe-inline'"
      '';
    in
    {
      options.ojuny.office = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Collabora Online and the ownCloud collaboration service.";
        };

        collaboraPort = lib.mkOption {
          type = lib.types.port;
          default = 9980;
          description = "Internal Collabora port.";
        };

        wopiPort = lib.mkOption {
          type = lib.types.port;
          default = 9300;
          description = "Internal ownCloud WOPI port.";
        };

        collaboraHostName = lib.mkOption {
          type = lib.types.str;
          default = "collabora";
          description = "Subdomain label for Collabora. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        wopiHostName = lib.mkOption {
          type = lib.types.str;
          default = "wopi";
          description = "Subdomain label for the WOPI endpoint. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };
      };

      config = {
        assertions = [
          {
            assertion = !cfg.enable || config.ojuny.owncloud.enable;
          message = "Office requires the ownCloud service to be enabled.";
        }
        {
          assertion = !cfg.enable || config.ojuny.proxy.enable;
          message = "Office requires the reverse proxy to be enabled.";
        }
        {
          assertion = !cfg.enable || owncloud.generateSecrets || owncloud.environmentFile != null;
          message = "Office needs generated ownCloud secrets or an ownCloud environment file.";
        }
      ];

      services.collabora-online = lib.mkIf cfg.enable {
        enable = true;
        port = cfg.collaboraPort;
        aliasGroups = [
          {
            host = "http://${cfg.wopiHostName}.${serviceDomain}:80";
            aliases = [ "http://${cfg.wopiHostName}\\.${serviceDomain}:80" ];
          }
        ];
        settings.storage.wopi."@allow" = true;
        extraArgs = [
          "--o:ssl.enable=false"
          "--o:ssl.termination=true"
        ];
      };

      environment.etc = lib.mkIf cfg.enable {
        "ocis/csp.yaml".text = csp;
      };

      services.ocis.environment = lib.mkIf cfg.enable {
        PROXY_CSP_CONFIG_FILE_LOCATION = "/etc/ocis/csp.yaml";
        COLLABORA_DOMAIN = "${cfg.collaboraHostName}.${serviceDomain}";
        FRONTEND_APP_HANDLER_SECURE_VIEW_APP_ADDR = "com.owncloud.api.collaboration.CollaboraOnline";
      };

      systemd.services.ocis-collaboration = lib.mkIf cfg.enable {
        description = "ownCloud Infinite Scale collaboration service";
        after = [ "ocis.service" ] ++ lib.optional owncloud.generateSecrets "ocis-secrets.service";
        requires = [ "ocis.service" ] ++ lib.optional owncloud.generateSecrets "ocis-secrets.service";
        wantedBy = [ "multi-user.target" ];
        environment = {
          OCIS_URL = ocisUrl;
          OCIS_CONFIG_DIR = ocisConfigDir;
          OCIS_BASE_DATA_PATH = owncloud.stateDir;
          OCIS_REVA_GATEWAY = "com.owncloud.api.gateway";
          MICRO_REGISTRY_ADDRESS = "127.0.0.1:9233";
          COLLABORATION_GRPC_ADDR = "127.0.0.1:9301";
          COLLABORATION_HTTP_ADDR = "127.0.0.1:${toString cfg.wopiPort}";
          COLLABORATION_APP_NAME = "CollaboraOnline";
          COLLABORATION_APP_PRODUCT = "Collabora";
          COLLABORATION_APP_ADDR = collaboraUrl;
          COLLABORATION_APP_INSECURE = "true";
          COLLABORATION_WOPI_SRC = wopiUrl;
          COLLABORATION_LOG_LEVEL = "info";
        };
        serviceConfig = {
          ExecStart = "${lib.getExe config.services.ocis.package} collaboration server";
          EnvironmentFile =
            lib.optional (owncloud.environmentFile != null) owncloud.environmentFile
            ++ lib.optional owncloud.generateSecrets secretsFile;
          User = "ocis";
          Group = "ocis";
          Restart = "always";
          StateDirectory = "ojuny/ocis";
        };
      };

      ojuny.services.collabora = lib.mkIf cfg.enable {
        enable = true;
        displayName = "Collabora";
        description = "Collabora Online document server";
        port = cfg.collaboraPort;
        protocol = "http";
        hostName = cfg.collaboraHostName;
        expose = "proxy";
        dashboard.enable = false;
        health.enable = false;
      };

      ojuny.services.wopi = lib.mkIf cfg.enable {
        enable = true;
        displayName = "WOPI";
        description = "ownCloud WOPI endpoint";
        port = cfg.wopiPort;
        protocol = "http";
        hostName = cfg.wopiHostName;
        expose = "proxy";
        dashboard.enable = false;
        health.enable = false;
      };
      };
    };
}
