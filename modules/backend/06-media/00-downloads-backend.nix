{ ... }:

{
  flake.modules.nixos.media-downloads-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.media.downloads;

      qbtPasswordScript = pkgs.writeText "ojuny-qbittorrent-password.py" ''
        import base64
        import hashlib
        import os
        import sys

        password_file, config_file = sys.argv[1], sys.argv[2]
        password = ""
        with open(password_file, "r", encoding="utf-8") as handle:
            for line in handle:
                if line.startswith("QBITTORRENT_PASSWORD="):
                    password = line.split("=", 1)[1].strip()
                    break

        if not password:
            sys.exit("missing QBITTORRENT_PASSWORD")

        salt = os.urandom(16)
        digest = hashlib.pbkdf2_hmac(
            "sha512",
            password.encode("utf-8"),
            salt,
            100000,
            64,
        )
        value = "@ByteArray({}:{})".format(
            base64.b64encode(salt).decode("ascii"),
            base64.b64encode(digest).decode("ascii"),
        )

        os.makedirs(os.path.dirname(config_file), exist_ok=True)
        with open(config_file, "w", encoding="utf-8") as handle:
            handle.write("[LegalNotice]\n")
            handle.write("Accepted=true\n\n")
            handle.write("[WebUI]\n")
            handle.write("Address=127.0.0.1\n")
            handle.write("AuthSubnetWhitelist=127.0.0.1/32\n")
            handle.write("AuthSubnetWhitelistEnabled=true\n")
            handle.write("LocalHostAuth=false\n")
            handle.write("Username=admin\n")
            handle.write("Password_PBKDF2={}\n".format(value))
      '';
    in
    {
      options.ojuny.media.downloads = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run qBittorrent as the media download client.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8080;
          description = "qBittorrent WebUI port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "qbt";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for the qBittorrent WebUI.";
        };

        profileDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/qbittorrent";
          description = "qBittorrent profile directory.";
        };

        passwordFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/qbittorrent/admin.env";
          description = "File containing QBITTORRENT_PASSWORD. Print or change it with ojuny-server.";
        };
      };

      config = {
        services.qbittorrent = lib.mkIf cfg.enable {
          enable = true;
          profileDir = cfg.profileDir;
          webuiPort = cfg.port;
          group = "media";
          openFirewall = false;
        };

        systemd.tmpfiles.rules = lib.mkIf cfg.enable [
          "d ${cfg.profileDir} 0755 ${config.services.qbittorrent.user} ${config.services.qbittorrent.group} -"
        ];

        systemd.services.qbittorrent = lib.mkIf cfg.enable {
          wants = [ "ojuny-qbittorrent-secrets.service" ];
          after = [ "ojuny-qbittorrent-secrets.service" ];
          # Downloads are shared with the *arr stack, which imports and
          # removes them: keep everything group-writable.
          serviceConfig.UMask = "0002";
        };

        systemd.services.ojuny-qbittorrent-secrets = lib.mkIf cfg.enable {
          description = "Generate the qBittorrent WebUI password";
          wantedBy = [ "multi-user.target" ];
          before = [ "qbittorrent.service" ];
          after = [ "systemd-tmpfiles-setup.service" ];
          path = [
            pkgs.coreutils
            pkgs.gnugrep
            pkgs.openssl
            pkgs.python3
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = false;
            UMask = "0077";
            ExecStartPost = "${pkgs.systemd}/bin/systemctl --no-block try-restart qbittorrent.service";
          };
          script = ''
            set -eu
            file=${lib.escapeShellArg cfg.passwordFile}
            config=${lib.escapeShellArg "${cfg.profileDir}/qBittorrent/config/qBittorrent.conf"}
            install -d -m 0700 "$(dirname "$file")"
            touch "$file"
            chmod 0600 "$file"
            if ! grep -q '^QBITTORRENT_PASSWORD=' "$file"; then
              printf 'QBITTORRENT_PASSWORD=%s\n' "$(openssl rand -hex 16)" >> "$file"
            fi
            ${pkgs.python3}/bin/python3 ${qbtPasswordScript} "$file" "$config"
            chown ${config.services.qbittorrent.user}:${config.services.qbittorrent.group} "$config"
          '';
        };

        ojuny.services.qbittorrent = lib.mkIf cfg.enable {
          enable = true;
          displayName = "qBittorrent";
          description = "Download client";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          publicHost = cfg.publicHost;
          expose = "proxy";
          proxy.localOnly = true;
          dashboard.category = "Media";
        };
      };
    };
}
