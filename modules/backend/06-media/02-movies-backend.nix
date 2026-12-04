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
        };

        ojuny.services.radarr = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Radarr";
          description = "Movie management";
          port = cfg.port;
          protocol = "http";
          hostName = "radarr";
          expose = media.expose;
          dashboard.category = "Media";
        };
      };
    };
}
