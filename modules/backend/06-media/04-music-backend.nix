{ ... }:

{
  flake.modules.nixos.media-music-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.media.music;
      media = config.ojuny.media;
    in
    {
      options.ojuny.media.music = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Lidarr.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8686;
          description = "Lidarr port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "lidarr";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };
      };

      config = {
        systemd.tmpfiles.rules = lib.mkIf cfg.enable [
          "d ${media.configRoot}/lidarr 0775 root media -"
        ];

        services.lidarr = lib.mkIf cfg.enable {
          enable = true;
          dataDir = "${media.configRoot}/lidarr";
          group = "media";
          openFirewall = false;
          settings.server.port = cfg.port;
          settings.auth = {
            method = "none";
            required = if media.expose == "proxy" then "DisabledForLocalhost" else "DisabledForLocalAddresses";
          };
        };

        ojuny.services.lidarr = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Lidarr";
          description = "Music management";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          expose = media.expose;
          dashboard.category = "Media";
        };
      };
    };
}
