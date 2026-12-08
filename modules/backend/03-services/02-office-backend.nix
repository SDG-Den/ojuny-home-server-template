{ ... }:

{
  flake.modules.nixos.system-office-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.office;
      serviceDomain = "${config.networking.hostName}.${config.ojuny.domain}";
      nextcloudHost = "${config.ojuny.nextcloud.hostName}.${serviceDomain}";
    in
    {
      options.ojuny.office = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Collabora Online for Nextcloud document editing.";
        };

        collaboraPort = lib.mkOption {
          type = lib.types.port;
          default = 9980;
          description = "Internal Collabora port.";
        };

        collaboraHostName = lib.mkOption {
          type = lib.types.str;
          default = "collabora";
          description = "Subdomain label for Collabora. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };
      };

      config = {
        assertions = [
          {
            assertion = !cfg.enable || config.ojuny.nextcloud.enable;
            message = "Office requires the Nextcloud service to be enabled.";
          }
          {
            assertion = !cfg.enable || config.ojuny.proxy.enable;
            message = "Office requires the reverse proxy to be enabled.";
          }
        ];

        services.collabora-online = lib.mkIf cfg.enable {
          enable = true;
          port = cfg.collaboraPort;
          aliasGroups = [
            {
              host = "http://${nextcloudHost}";
              aliases = [ "http://${nextcloudHost}" ];
            }
          ];
          settings.storage.wopi."@allow" = true;
          extraArgs = [
            "--o:ssl.enable=false"
            "--o:ssl.termination=true"
          ];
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
      };
    };
}
