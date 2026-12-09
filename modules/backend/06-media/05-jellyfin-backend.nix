{ ... }:

{
  flake.modules.nixos.media-jellyfin-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.media.jellyfin;
      media = config.ojuny.media;
      movies = config.ojuny.media.movies;
      shows = config.ojuny.media.shows;
      seerrBind = if media.expose == "proxy" then "127.0.0.1" else "0.0.0.0";

      # Present once Jellyfin's machine account exists and the local bootstrap
      # is finished. From then on the LDAP plugin owns authentication.
      bootstrapMarker = "/var/lib/ojuny/jellyfin-bootstrap-complete";

      jellyfinLdapPlugin = pkgs.fetchurl {
        url = "https://github.com/jellyfin/jellyfin-plugin-ldapauth/releases/download/v24/ldap-authentication_24.0.0.0.zip";
        sha256 = "3be1f9d6a6ce9ea375e556dd30136d178a8dbe35cbe866d30d3451dc3ff7e804";
      };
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
        systemd.tmpfiles.rules = lib.mkIf cfg.seerr.enable [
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

        # Phase 1: keep the LDAP plugin out until the machine account exists.
        # Jellyfin binds a user to whichever provider authenticated it; if LDAP
        # is loaded before the machine account is created, the first account
        # can end up bound to the plugin and become unauthenticatable when the
        # plugin is absent. The marker gates both bootstrap and plugin install.
        systemd.services.ojuny-jellyfin-ldap-uninstall = lib.mkIf cfg.enable {
          description = "Keep Jellyfin plugin-free until the machine account exists";
          wantedBy = [ "multi-user.target" ];
          before = [ "jellyfin.service" ];
          after = [ "systemd-tmpfiles-setup.service" ];
          unitConfig.ConditionPathExists = "!${bootstrapMarker}";
          path = [ pkgs.coreutils ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = false;
          };
          script = ''
            set -eu
            rm -rf ${lib.escapeShellArg "${media.configRoot}/jellyfin/data/plugins/LDAP-Auth"}
          '';
        };

        # Phase 2: install the plugin and its configuration, then restart
        # Jellyfin so LDAP takes over. Only runs after provisioning has
        # finished successfully, which is what the marker records.
        systemd.services.ojuny-jellyfin-ldap = lib.mkIf cfg.enable {
          description = "Install and configure the Jellyfin LDAP plugin";
          wantedBy = [ "multi-user.target" ];
          after = [
            "ojuny-media-provision.service"
            "ojuny-ldap-secrets.service"
            "systemd-tmpfiles-setup.service"
          ];
          requires = [ "ojuny-media-provision.service" ];
          unitConfig.ConditionPathExists = bootstrapMarker;
          path = [
            pkgs.coreutils
            pkgs.gnused
            pkgs.unzip
          ];
          serviceConfig = {
            Type = "oneshot";
            # Not RemainAfterExit: the unit must re-run whenever this script
            # changes, so regenerated plugin configuration is never stale.
            RemainAfterExit = false;
            UMask = "0027";
          };
          script = ''
            set -eu
            data=${lib.escapeShellArg "${media.configRoot}/jellyfin/data"}
            plugin="$data/plugins/LDAP-Auth"
            configurations="$data/plugins/configurations"
            install -d -m 0750 -o jellyfin -g media "$data/plugins" "$configurations"
            rm -rf "$plugin"
            install -d -m 0750 -o jellyfin -g media "$plugin"
            unzip -q -o ${jellyfinLdapPlugin} -d "$plugin"
            chown -R jellyfin:media "$plugin"

            password="$(sed -n 's/^LDAP_ADMIN_PASSWORD=//p' ${lib.escapeShellArg "${config.ojuny.ldap.stateDir}/admin-password"})"
            cat > "$configurations/LDAP-Auth.xml" <<EOF
            <?xml version="1.0" encoding="utf-8"?>
            <PluginConfiguration xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
              <LdapServer>127.0.0.1</LdapServer>
              <LdapPort>${toString config.ojuny.ldap.port}</LdapPort>
              <UseSsl>false</UseSsl>
              <UseStartTls>false</UseStartTls>
              <SkipSslVerify>false</SkipSslVerify>
              <LdapBindUser>cn=admin,${config.ojuny.ldap.baseDn}</LdapBindUser>
              <LdapBindPassword>$password</LdapBindPassword>
              <LdapBaseDn>ou=people,${config.ojuny.ldap.baseDn}</LdapBaseDn>
              <LdapSearchFilter>(uid={username})</LdapSearchFilter>
              <LdapAdminBaseDn>ou=groups,${config.ojuny.ldap.baseDn}</LdapAdminBaseDn>
              <LdapAdminFilter>(memberUid={username})</LdapAdminFilter>
              <EnableLdapAdminFilterMemberUid>true</EnableLdapAdminFilterMemberUid>
              <LdapSearchAttributes>uid, cn, mail</LdapSearchAttributes>
              <CreateUsersFromLdap>true</CreateUsersFromLdap>
              <LdapUidAttribute>uid</LdapUidAttribute>
              <LdapUsernameAttribute>uid</LdapUsernameAttribute>
              <LdapPasswordAttribute>userPassword</LdapPasswordAttribute>
              <EnableAllFolders>true</EnableAllFolders>
            </PluginConfiguration>
            EOF
            chown jellyfin:media "$configurations/LDAP-Auth.xml"
            chmod 0640 "$configurations/LDAP-Auth.xml"

            ${pkgs.systemd}/bin/systemctl --no-block try-restart jellyfin.service
          '';
        };

        systemd.services.jellyfin = lib.mkIf cfg.enable {
          after = [ "ojuny-jellyfin-ldap-uninstall.service" ];
          wants = [ "ojuny-jellyfin-ldap-uninstall.service" ];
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
          # Seerr reaches the stack through the proxy's internal vhosts. The
          # container inherits the host resolver (127.0.0.1), which is
          # unreachable inside the namespace, so pin each vhost name to the
          # host gateway explicitly instead of relying on DNS.
          extraOptions = [
            "--add-host=${cfg.hostName}.${config.networking.hostName}.${config.ojuny.domain}:host-gateway"
            "--add-host=${movies.hostName}.${config.networking.hostName}.${config.ojuny.domain}:host-gateway"
            "--add-host=${shows.hostName}.${config.networking.hostName}.${config.ojuny.domain}:host-gateway"
          ];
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
