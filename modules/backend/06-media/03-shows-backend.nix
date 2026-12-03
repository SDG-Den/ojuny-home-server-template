{ ... }:

{
  flake.modules.nixos.media-shows-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.media.shows;
      media = config.ojuny.media;
    in
    {
      options.ojuny.media.shows = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Sonarr.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8989;
          description = "Sonarr port.";
        };
      };

      config = {
        systemd.tmpfiles.rules = lib.mkIf cfg.enable [
          "d ${media.configRoot}/sonarr 0775 root media -"
        ];

        services.sonarr = lib.mkIf cfg.enable {
          enable = true;
          dataDir = "${media.configRoot}/sonarr";
          group = "media";
          openFirewall = false;
          settings.server.port = cfg.port;
        };

        ojuny.services.sonarr = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Sonarr";
          description = "TV show management";
          port = cfg.port;
          protocol = "http";
          hostName = "sonarr";
          expose = media.expose;
          dashboard.category = "Media";
        };
      };
    };
}
