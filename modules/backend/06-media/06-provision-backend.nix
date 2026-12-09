{ ... }:

{
  flake.modules.nixos.media-provision-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.media;
      downloads = cfg.downloads;
    in
    {
      options.ojuny.media = {
        integrate = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Provision the media stack through the service APIs.";
        };

        indexers = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "1337x"
            "The Pirate Bay"
            "YTS"
            "EZTV"
            "TorrentGalaxy"
            "LimeTorrents"
            "Internet Archive"
            "Academic Torrents"
            "Nyaa"
          ];
          description = "Public Prowlarr indexers to add. Credential-based indexers stay manual.";
        };

        adminPasswordFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/media/admin.env";
          description = "File containing MEDIA_ADMIN_PASSWORD. Print or change it with ojuny-server.";
        };
      };

      config = {
        users.users = lib.mkMerge [
          (lib.mkIf cfg.movies.enable { radarr.extraGroups = [ "media" ]; })
          (lib.mkIf cfg.shows.enable { sonarr.extraGroups = [ "media" ]; })
          (lib.mkIf cfg.music.enable { lidarr.extraGroups = [ "media" ]; })
          (lib.mkIf downloads.enable { qbittorrent.extraGroups = [ "media" ]; })
          (lib.mkIf cfg.jellyfin.enable { jellyfin.extraGroups = [ "media" ]; })
        ];

        systemd.tmpfiles.rules = lib.mkIf cfg.integrate [
          "d ${cfg.root}/movies 0775 root media -"
          "d ${cfg.root}/tv 0775 root media -"
          "d ${cfg.root}/music 0775 root media -"
        ];

        systemd.services.ojuny-media-secrets = lib.mkIf cfg.integrate {
          description = "Generate the media admin password";
          wantedBy = [ "multi-user.target" ];
          before = [ "ojuny-media-provision.service" ];
          path = [
            pkgs.coreutils
            pkgs.gnugrep
            pkgs.openssl
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = false;
            UMask = "0077";
          };
          script = ''
            set -eu
            file=${lib.escapeShellArg cfg.adminPasswordFile}
            dir="$(dirname "$file")"
            # The password file lives in the shared media root. Never tighten
            # the mode of a directory that already exists: other services run
            # as different users and must still be able to traverse it.
            if [ ! -d "$dir" ]; then
              install -d -m 0755 "$dir"
            fi
            touch "$file"
            chmod 0600 "$file"
            if ! grep -q '^MEDIA_ADMIN_PASSWORD=' "$file"; then
              printf 'MEDIA_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 16)" >> "$file"
            fi
          '';
        };

        systemd.services.ojuny-media-provision = lib.mkIf cfg.integrate {
          description = "Provision the media stack";
          wantedBy = [ "multi-user.target" ];
          requires = [ "ojuny-media-secrets.service" ];
          after = [
            "ojuny-media-secrets.service"
            "qbittorrent.service"
            "prowlarr.service"
            "radarr.service"
            "sonarr.service"
            "lidarr.service"
            "jellyfin.service"
            "docker-seerr.service"
            "caddy.service"
          ];
          path = [
            pkgs.coreutils
            pkgs.curl
            pkgs.jq
            pkgs.python3
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          environment = {
            MEDIA_ROOT = cfg.root;
            MEDIA_PASSWORD_FILE = cfg.adminPasswordFile;
            INDEXERS = lib.concatStringsSep "," cfg.indexers;
            QBIT_ENABLE = if downloads.enable then "1" else "0";
            QBIT_PORT = toString downloads.port;
            QBIT_PASSWORD_FILE = downloads.passwordFile;
            PROWLARR_ENABLE = if cfg.prowlarr.enable then "1" else "0";
            PROWLARR_PORT = toString cfg.prowlarr.port;
            PROWLARR_DATA = "${cfg.configRoot}/prowlarr";
            RADARR_ENABLE = if cfg.movies.enable then "1" else "0";
            RADARR_PORT = toString cfg.movies.port;
            RADARR_DATA = "${cfg.configRoot}/radarr";
            SONARR_ENABLE = if cfg.shows.enable then "1" else "0";
            SONARR_PORT = toString cfg.shows.port;
            SONARR_DATA = "${cfg.configRoot}/sonarr";
            LIDARR_ENABLE = if cfg.music.enable then "1" else "0";
            LIDARR_PORT = toString cfg.music.port;
            LIDARR_DATA = "${cfg.configRoot}/lidarr";
            JELLYFIN_ENABLE = if cfg.jellyfin.enable then "1" else "0";
            JELLYFIN_PORT = "8096";
            JELLYFIN_BOOTSTRAP_MARKER = "/var/lib/ojuny/jellyfin-bootstrap-complete";
            JELLYFIN_CONFIG_DIR = "${cfg.configRoot}/jellyfin/config";
            JELLYFIN_DATA_DIR = "${cfg.configRoot}/jellyfin/data/data";
            SYSTEMCTL = "${pkgs.systemd}/bin/systemctl";
            SEERR_ENABLE = if cfg.jellyfin.seerr.enable then "1" else "0";
            SEERR_PORT = toString cfg.jellyfin.seerr.port;
            SEERR_CONFIG_DIR = "${cfg.configRoot}/seerr";
            # Seerr runs in a container and inherits the host resolver, which
            # is unreachable inside the namespace. Reach Jellyfin through the
            # proxy's internal vhost (pinned to the gateway in the container)
            # when media services are proxied, otherwise talk to the bridge
            # gateway on Jellyfin's own port.
            SEERR_JELLYFIN_HOST =
              if cfg.expose == "proxy" then
                "${cfg.jellyfin.hostName}.${config.networking.hostName}.${config.ojuny.domain}"
              else
                "172.17.0.1";
            SEERR_JELLYFIN_PORT = if cfg.expose == "proxy" then "80" else "8096";
            SEERR_RADARR_HOST =
              if cfg.expose == "proxy" then
                "${cfg.movies.hostName}.${config.networking.hostName}.${config.ojuny.domain}"
              else
                "172.17.0.1";
            SEERR_RADARR_PORT = if cfg.expose == "proxy" then "80" else toString cfg.movies.port;
            SEERR_SONARR_HOST =
              if cfg.expose == "proxy" then
                "${cfg.shows.hostName}.${config.networking.hostName}.${config.ojuny.domain}"
              else
                "172.17.0.1";
            SEERR_SONARR_PORT = if cfg.expose == "proxy" then "80" else toString cfg.shows.port;
          };
          script = "${pkgs.python3}/bin/python3 ${./media-provision.py}";
        };
      };
    };
}
