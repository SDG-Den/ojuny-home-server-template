{ ... }:

{
  flake.modules.nixos.media-movies-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.media.movies;
      media = config.ojuny.media;
    in
    {
      options.ojuny.media.movies = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Radarr.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 7878;
          description = "Radarr port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "radarr";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };
      };

      config = {
        systemd.tmpfiles.rules = lib.mkIf cfg.enable [
          "d ${media.configRoot}/radarr 0775 root media -"
        ];

        services.radarr = lib.mkIf cfg.enable {
          enable = true;
          dataDir = "${media.configRoot}/radarr";
          group = "media";
          openFirewall = false;
          settings.server.port = cfg.port;
          settings.auth = {
            method = "none";
            required = if media.expose == "proxy" then "DisabledForLocalhost" else "DisabledForLocalAddresses";
          };
        };

        ojuny.services.radarr = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Radarr";
          description = "Movie management";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          expose = media.expose;
          dashboard.category = "Media";
        };
      };
    };
}
