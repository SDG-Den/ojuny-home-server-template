{ ... }:

{
  flake.modules.nixos.media-jellyfin-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.media.jellyfin;
      media = config.ojuny.media;
      seerrBind = if media.expose == "proxy" then "127.0.0.1" else "0.0.0.0";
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

        seerr = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = false;
            description = "Run Seerr.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 5056;
            description = "Seerr host port.";
          };

          hostName = lib.mkOption {
            type = lib.types.str;
            default = "seerr";
            description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
          };

          image = lib.mkOption {
            type = lib.types.str;
            default = "ghcr.io/seerr-team/seerr:latest";
            description = "Seerr container image.";
          };
        };
      };

      config = {
        # Jellyfin's own module (services.jellyfin) creates and owns
        # configDir/dataDir/logDir/cacheDir as the Jellyfin user. Do not add
        # competing rules here: they would leave the directories owned by
        # root:media, which the unit cannot write to under PrivateUsers.
        systemd.tmpfiles.rules = lib.mkIf (cfg.enable || cfg.seerr.enable) [
          "d ${media.configRoot}/seerr 0775 1000 1000 -"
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

        virtualisation.docker.enable = lib.mkIf cfg.seerr.enable true;
        virtualisation.oci-containers.backend = lib.mkIf cfg.seerr.enable "docker";

        virtualisation.oci-containers.containers.seerr = lib.mkIf cfg.seerr.enable {
          image = cfg.seerr.image;
          ports = [ "${seerrBind}:${toString cfg.seerr.port}:5055" ];
          volumes = [ "${media.configRoot}/seerr:/app/config" ];
          environment = {
            TZ = config.time.timeZone;
          };
        };

        ojuny.services.seerr = lib.mkIf cfg.seerr.enable {
          enable = true;
          displayName = "Seerr";
          description = "Media request manager";
          port = cfg.seerr.port;
          protocol = "http";
          hostName = cfg.seerr.hostName;
          expose = media.expose;
          dashboard.category = "Media";
        };
      };
    };
}
