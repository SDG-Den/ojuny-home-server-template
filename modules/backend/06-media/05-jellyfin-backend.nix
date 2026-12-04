{ ... }:

{
  flake.modules.nixos.media-jellyfin-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.media.jellyfin;
      media = config.ojuny.media;
      jellyseerrBind = if media.expose == "proxy" then "127.0.0.1" else "0.0.0.0";
    in
    {
      options.ojuny.media.jellyfin = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Jellyfin.";
        };

        hardwareAcceleration = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable hardware transcoding.";
        };

        hardwareType = lib.mkOption {
          type = lib.types.enum [
            "none"
            "amf"
            "qsv"
            "nvenc"
            "v4l2m2m"
            "vaapi"
            "rkmpp"
          ];
          default = "none";
          description = "Jellyfin hardware acceleration type.";
        };

        hardwareDevice = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Hardware acceleration device. Empty lets Jellyfin choose.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "jellyfin";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        jellyseerr = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Run Jellyseerr.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 5056;
            description = "Jellyseerr host port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "jellyseerr";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };

          image = lib.mkOption {
            type = lib.types.str;
            default = "fallenbagel/jellyseerr:latest";
            description = "Jellyseerr container image.";
          };
        };
      };

      config = {
        systemd.tmpfiles.rules = lib.mkIf (cfg.enable || cfg.jellyseerr.enable) [
          "d ${media.configRoot}/jellyfin 0775 root media -"
          "d ${media.configRoot}/jellyfin/config 0775 root media -"
          "d ${media.configRoot}/jellyfin/data 0775 root media -"
          "d ${media.root}/cache/jellyfin 0775 root media -"
          "d ${media.configRoot}/jellyseerr 0775 root media -"
        ];

        services.jellyfin = lib.mkIf cfg.enable {
          enable = true;
          group = "media";
          openFirewall = false;
          configDir = "${media.configRoot}/jellyfin/config";
          dataDir = "${media.configRoot}/jellyfin/data";
          cacheDir = "${media.root}/cache/jellyfin";
          hardwareAcceleration = {
            enable = cfg.hardwareAcceleration;
            type = cfg.hardwareType;
            device = if cfg.hardwareDevice != "" then cfg.hardwareDevice else null;
          };
        };

        ojuny.services.jellyfin = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Jellyfin";
          description = "Media server";
          port = 8096;
          protocol = "http";
          hostName = cfg.hostName;
          expose = media.expose;
          dashboard.category = "Media";
        };

        virtualisation.docker.enable = lib.mkIf cfg.jellyseerr.enable true;
        virtualisation.oci-containers.backend = lib.mkIf cfg.jellyseerr.enable "docker";

        virtualisation.oci-containers.containers.jellyseerr = lib.mkIf cfg.jellyseerr.enable {
          image = cfg.jellyseerr.image;
          ports = [ "${jellyseerrBind}:${toString cfg.jellyseerr.port}:5055" ];
          volumes = [ "${media.configRoot}/jellyseerr:/app/config" ];
          environment = {
            TZ = config.time.timeZone;
          };
        };

        ojuny.services.jellyseerr = lib.mkIf cfg.jellyseerr.enable {
          enable = true;
          displayName = "Jellyseerr";
          description = "Media request manager";
          port = cfg.jellyseerr.port;
          protocol = "http";
          hostName = cfg.jellyseerr.hostName;
          expose = media.expose;
          dashboard.category = "Media";
        };
      };
    };
}
