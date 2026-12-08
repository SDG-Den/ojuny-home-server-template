{ ... }:

{
  flake.modules.nixos.system-nextcloud-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.nextcloud;
      serviceDomain = "${config.networking.hostName}.${config.ojuny.domain}";
      fqdn = "${cfg.hostName}.${serviceDomain}";

      hasPublicHost = cfg.publicHost != null && cfg.publicHost != "";
      publicBase =
        if hasPublicHost then
          "${if config.ojuny.proxy.tls then "https" else "http"}://${cfg.publicHost}"
        else
          null;
      baseUrl = if publicBase != null then publicBase else "http://${fqdn}";

      ldap = config.ojuny.ldap;
      office = config.ojuny.office;
      collaboraUrl = "http://${office.collaboraHostName}.${serviceDomain}";

      adminDir = "/var/lib/ojuny/nextcloud";
      adminEnv = "${adminDir}/admin.env";
      adminPassword = "${adminDir}/admin-password";
      ldapPassword = "/var/lib/ojuny/ldap/admin-password";
      occ = "${config.services.nextcloud.occ}/bin/nextcloud-occ";

      nextcloudApps = config.services.nextcloud.package.packages.apps;
    in
    {
      options.ojuny.nextcloud = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Nextcloud with files, WebDAV, calendars, contacts and Collabora document editing.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "cloud";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for Nextcloud. The reverse proxy serves it with the public TLS certificate.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8085;
          description = "Loopback port used by Nextcloud's internal nginx.";
        };

        maxUploadSize = lib.mkOption {
          type = lib.types.str;
          default = "16G";
          description = "Maximum upload size.";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = config.ojuny.proxy.enable;
            message = "Nextcloud requires the reverse proxy to be enabled.";
          }
        ];

        services.nextcloud = {
          enable = true;
          hostName = fqdn;
          https = false;
          maxUploadSize = cfg.maxUploadSize;

          config = {
            dbtype = "pgsql";
            dbname = "nextcloud";
            dbuser = "nextcloud";
          };

          database.createLocally = true;

          settings = {
            trusted_domains = [
              fqdn
              "localhost"
              "127.0.0.1"
            ]
            ++ lib.optional hasPublicHost cfg.publicHost;
            trusted_proxies = [ "127.0.0.1" ];
            overwriteprotocol = if hasPublicHost then "https" else "http";
            "overwrite.cli.url" = baseUrl;
          };

          extraApps = {
            inherit (nextcloudApps) calendar contacts richdocuments;
          };
          extraAppsEnable = true;
        };

        services.nginx.virtualHosts.${fqdn}.listen = [
          {
            addr = "127.0.0.1";
            port = cfg.port;
            ssl = false;
          }
        ];

        users.users.nextcloud.extraGroups = [ "ldap-clients" ];

        environment.etc."ojuny/nextcloud/url".text = baseUrl;

        systemd.services.ojuny-nextcloud-secrets = {
          description = "Generate the Nextcloud admin password";
          wantedBy = [ "multi-user.target" ];
          before = [ "ojuny-nextcloud-admin.service" ];
          path = [
            pkgs.coreutils
            pkgs.gnused
            pkgs.openssl
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            UMask = "0077";
          };
          script = ''
            set -eu
            dir=${lib.escapeShellArg adminDir}
            install -d -m 0711 "$dir"

            if [ ! -s ${lib.escapeShellArg adminEnv} ]; then
              printf 'NEXTCLOUD_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 24)" > ${lib.escapeShellArg adminEnv}
            fi
            chmod 0600 ${lib.escapeShellArg adminEnv}

            password="$(sed -n 's/^NEXTCLOUD_ADMIN_PASSWORD=//p' ${lib.escapeShellArg adminEnv})"
            [ -n "$password" ] || {
              echo "missing NEXTCLOUD_ADMIN_PASSWORD" >&2
              exit 1
            }
            printf '%s' "$password" > ${lib.escapeShellArg adminPassword}
            chown nextcloud:nextcloud ${lib.escapeShellArg adminPassword}
            chmod 0400 ${lib.escapeShellArg adminPassword}
          '';
        };

        systemd.services.ojuny-nextcloud-admin = {
          description = "Create the Nextcloud administrator";
          wantedBy = [ "multi-user.target" ];
          after = [
            "nextcloud-setup.service"
            "ojuny-nextcloud-secrets.service"
          ];
          requires = [
            "nextcloud-setup.service"
            "ojuny-nextcloud-secrets.service"
          ];
          path = [
            pkgs.coreutils
            config.services.nextcloud.occ
          ];
          environment.HOME = config.services.nextcloud.home;
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            User = "nextcloud";
            Group = "nextcloud";
            UMask = "0077";
          };
          script = ''
            set -eu
            occ=${lib.escapeShellArg occ}
            if ! "$occ" user:info admin >/dev/null 2>&1; then
              OC_PASS="$(cat ${lib.escapeShellArg adminPassword})" \
                "$occ" user:add \
                  --password-from-env \
                  --display-name ${lib.escapeShellArg "Nextcloud admin"} \
                  --email ${lib.escapeShellArg "admin@${serviceDomain}"} \
                  admin
              "$occ" group:adduser admin admin
            fi
          '';
        };

        systemd.services.ojuny-nextcloud-ldap = {
          description = "Configure Nextcloud LDAP and document editing";
          wantedBy = [ "multi-user.target" ];
          after = [
            "nextcloud-setup.service"
            "ojuny-nextcloud-admin.service"
            "ojuny-ldap-secrets.service"
            "openldap.service"
          ];
          requires = [
            "nextcloud-setup.service"
            "ojuny-nextcloud-admin.service"
            "ojuny-ldap-secrets.service"
            "openldap.service"
          ];
          path = [
            pkgs.coreutils
            pkgs.gnused
            config.services.nextcloud.occ
          ];
          environment.HOME = config.services.nextcloud.home;
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            User = "nextcloud";
            Group = "nextcloud";
            UMask = "0077";
          };
          script = ''
            set -eu
            occ=${lib.escapeShellArg occ}
            password_file=${lib.escapeShellArg ldapPassword}
            password="$(sed -n 's/^LDAP_ADMIN_PASSWORD=//p' "$password_file")"
            [ -n "$password" ] || password="$(cat "$password_file")"

            "$occ" app:enable user_ldap || true
            if ! "$occ" ldap:show-config s01 >/dev/null 2>&1; then
              "$occ" ldap:create-empty-config >/dev/null
            fi

            "$occ" ldap:set-config s01 ldapHost 127.0.0.1
            "$occ" ldap:set-config s01 ldapPort ${toString ldap.port}
            "$occ" ldap:set-config s01 ldapTLS 0
            "$occ" ldap:set-config s01 ldapAgentName ${lib.escapeShellArg "cn=admin,${ldap.baseDn}"}
            "$occ" ldap:set-config s01 ldapAgentPassword "$password"
            "$occ" ldap:set-config s01 ldapBase ${lib.escapeShellArg ldap.baseDn}
            "$occ" ldap:set-config s01 ldapBaseUsers ${lib.escapeShellArg "ou=people,${ldap.baseDn}"}
            "$occ" ldap:set-config s01 ldapBaseGroups ${lib.escapeShellArg "ou=groups,${ldap.baseDn}"}
            "$occ" ldap:set-config s01 ldapUserFilter '(objectClass=inetOrgPerson)'
            "$occ" ldap:set-config s01 ldapLoginFilter '(&(objectClass=inetOrgPerson)(uid=%uid))'
            "$occ" ldap:set-config s01 ldapUserDisplayName cn
            "$occ" ldap:set-config s01 ldapEmailAttribute mail
            "$occ" ldap:set-config s01 ldapGroupFilter '(objectClass=posixGroup)'
            "$occ" ldap:set-config s01 ldapGroupDisplayName cn
            "$occ" ldap:set-config s01 ldapGroupMemberAssocAttr memberUid
            "$occ" ldap:set-config s01 ldapExpertUUIDUserAttr uid
            "$occ" ldap:set-config s01 ldapExpertUUIDGroupAttr cn
            "$occ" ldap:set-config s01 ldapConfigurationActive 1

            ${lib.optionalString office.enable ''
              "$occ" app:enable richdocuments || true
              "$occ" config:app:set richdocuments wopi_url --value=${lib.escapeShellArg collaboraUrl}
              "$occ" config:app:set richdocuments wopi_allowlist --value='127.0.0.1,::1'
            ''}
          '';
        };

        ojuny.services.nextcloud = {
          enable = true;
          displayName = "Nextcloud";
          description = "Files, WebDAV, calendars, contacts and documents";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          publicHost = cfg.publicHost;
          expose = "proxy";
          proxy.localOnly = true;
          dashboard.category = "Services";
          health.path = "/status.php";
        };

        ojuny.backup.paths = lib.mkAfter [ config.services.nextcloud.home ];
      };
    };
}
