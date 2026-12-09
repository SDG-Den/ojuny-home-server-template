{ ... }:

{
  flake.modules.nixos.media-stack-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.media;
    in
    {
      options.ojuny.media = {
        root = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/media";
          description = "Media library and download root. Point this at a mounted data disk or share.";
        };

        configRoot = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/media-config";
          description = "Service configuration and metadata root.";
        };

        downloadRoot = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/media/downloads";
          description = "Downloads root.";
        };

        expose = lib.mkOption {
          type = lib.types.enum [
            "direct"
            "proxy"
          ];
          default = "proxy";
          description = "Expose media services directly or through the reverse proxy.";
        };

        prowlarr = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Run Prowlarr.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 9696;
            description = "Prowlarr port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "prowlarr";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };
        };

        bazarr = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Run Bazarr.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 6767;
            description = "Bazarr port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "bazarr";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };
        };
      };

      config = {
        users.groups.media = { };

        systemd.tmpfiles.rules = [
          "d ${cfg.root} 0775 root media -"
          "d ${cfg.downloadRoot} 0775 root media -"
          "d ${cfg.configRoot} 0775 root media -"
        ];

        services.prowlarr = lib.mkIf cfg.prowlarr.enable {
          enable = true;
          dataDir = "${cfg.configRoot}/prowlarr";
          openFirewall = false;
          settings.server.port = cfg.prowlarr.port;
          settings.auth = {
            method = "none";
            # This Sonarr version has no fully-disabled mode. With the proxy
            # in front, only loopback (Caddy) may skip auth; in direct mode
            # LAN clients may.
            required = if cfg.expose == "proxy" then "DisabledForLocalhost" else "DisabledForLocalAddresses";
          };
        };

        services.bazarr = lib.mkIf cfg.bazarr.enable {
          enable = true;
          dataDir = "${cfg.configRoot}/bazarr";
          group = "media";
          openFirewall = false;
          settings.general.port = cfg.bazarr.port;
          settings.auth.type = "None";
        };

        ojuny.services.prowlarr = lib.mkIf cfg.prowlarr.enable {
          enable = true;
          displayName = "Prowlarr";
          description = "Indexer manager";
          port = cfg.prowlarr.port;
          protocol = "http";
          hostName = cfg.prowlarr.hostName;
          expose = cfg.expose;
          dashboard.category = "Media";
        };

        ojuny.services.bazarr = lib.mkIf cfg.bazarr.enable {
          enable = true;
          displayName = "Bazarr";
          description = "Subtitle manager";
          port = cfg.bazarr.port;
          protocol = "http";
          hostName = cfg.bazarr.hostName;
          expose = cfg.expose;
          dashboard.category = "Media";
        };

        ojuny.backup.paths = lib.mkAfter [ cfg.configRoot ];
        ojuny.backup.exclude = lib.mkAfter [ cfg.root ];
      };
    };
}
