{ ... }:

{
  flake.modules.nixos.media-rescan-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.media.rescan;
      media = config.ojuny.media;
    in
    {
      options.ojuny.media.rescan = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Periodically re-search monitored media that is missing but was never queued.";
        };

        interval = lib.mkOption {
          type = lib.types.str;
          default = "6h";
          description = "Delay between rescan passes, in systemd time syntax.";
        };

        maxSearches = lib.mkOption {
          type = lib.types.int;
          default = 5;
          description = "Maximum number of searches queued per pass.";
        };
      };

      config = {
        systemd.services.ojuny-media-rescan = lib.mkIf cfg.enable {
          description = "Re-search missing media after transient failures";
          after = [
            "sonarr.service"
            "radarr.service"
          ];
          path = [
            pkgs.python3
            pkgs.coreutils
          ];
          environment = {
            SONARR_ENABLE = if media.shows.enable then "1" else "0";
            SONARR_PORT = toString media.shows.port;
            SONARR_DATA = "${media.configRoot}/sonarr";
            RADARR_ENABLE = if media.movies.enable then "1" else "0";
            RADARR_PORT = toString media.movies.port;
            RADARR_DATA = "${media.configRoot}/radarr";
            STATE_FILE = "/var/lib/ojuny/media-rescan-state.json";
            MAX_SEARCHES = toString cfg.maxSearches;
          };
          serviceConfig = {
            Type = "oneshot";
            UMask = "0077";
          };
          script = "${pkgs.python3}/bin/python3 ${./media-rescan.py}";
        };

        systemd.timers.ojuny-media-rescan = lib.mkIf cfg.enable {
          description = "Periodic rescan of missing media";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "15min";
            OnUnitActiveSec = cfg.interval;
            Persistent = true;
          };
        };
      };
    };
}
