{ ... }:

{
  flake.modules.nixos.users-ldap-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.ldap;

      normalUsers = lib.filterAttrs (_: user: user.isNormalUser) config.users.users;

      usableUsers = lib.filterAttrs (
        _: user:
        user.hashedPassword != null
        && user.hashedPassword != ""
        && user.hashedPassword != "!"
        && user.hashedPassword != "*"
      ) normalUsers;

      userNameList = lib.attrNames usableUsers;
      userNameIndex = lib.imap0 (index: name: { inherit name index; }) userNameList;
      baseDcValue = lib.removePrefix "dc=" (lib.head (lib.splitString "," cfg.baseDn));

      mkUserEntry =
        { name, index }:
        let
          user = usableUsers.${name};
        in
        ''
          dn: uid=${name},ou=people,${cfg.baseDn}
          objectClass: inetOrgPerson
          objectClass: posixAccount
          uid: ${name}
          cn: ${name}
          sn: ${name}
          mail: ${name}@${config.networking.hostName}.${config.ojuny.domain}
          uidNumber: ${toString (if user.uid != null then user.uid else 2000 + index)}
          gidNumber: 100
          homeDirectory: ${user.home}
          loginShell: ${if user.shell != null then toString user.shell else "/run/current-system/sw/bin/bash"}
          userPassword: {CRYPT}${user.hashedPassword}
          objectClass: extensibleObject
          ${memberOfLines name}
        '';

      userEntries = lib.concatMapStringsSep "\n" mkUserEntry userNameIndex;

      adminUsers = lib.filter (name: builtins.elem "wheel" usableUsers.${name}.extraGroups) userNameList;
      memberLines = names: lib.concatMapStringsSep "\n" (name: "memberUid: ${name}") names;

      # Our groups are posixGroups (memberUid), so directories do not expose
      # memberOf on users by themselves. Derive it from the same membership
      # lists for consumers that map roles from memberOf (wg-portal, ...).
      groupMembers = {
        users = userNameList;
        admins = adminUsers;
        admin = adminUsers;
      };

      memberOfLines =
        name:
        lib.concatMapStringsSep "\n" (
          group: "memberOf: cn=${group},ou=groups,${cfg.baseDn}"
        ) (lib.attrNames (lib.filterAttrs (_: members: builtins.elem name members) groupMembers));

      # memberOf is not part of core/cosine/inetorgperson/nis; define it the
      # way Active Directory does so extensibleObject entries may carry it.
      # Schema includes are LDIF entries, not raw schema text.
      memberOfSchema = pkgs.writeText "memberof.schema" ''
        dn: cn=memberof,cn=schema,cn=config
        objectClass: olcSchemaConfig
        cn: memberof
        olcAttributeTypes: ( 1.2.840.113556.1.4.656 NAME 'memberOf' DESC 'Group that the entry belongs to' EQUALITY distinguishedNameMatch SYNTAX 1.3.6.1.4.1.1466.115.121.1.12 )
      '';

      ldif = ''
        dn: ${cfg.baseDn}
        objectClass: dcObject
        objectClass: organization
        dc: ${baseDcValue}
        o: Ojuny

        dn: ou=people,${cfg.baseDn}
        objectClass: organizationalUnit
        ou: people

        ${userEntries}

        dn: ou=groups,${cfg.baseDn}
        objectClass: organizationalUnit
        ou: groups

        dn: cn=users,ou=groups,${cfg.baseDn}
        objectClass: posixGroup
        cn: users
        gidNumber: 100
        ${memberLines userNameList}

        dn: cn=admins,ou=groups,${cfg.baseDn}
        objectClass: posixGroup
        cn: admins
        gidNumber: 101
        ${memberLines adminUsers}

        dn: cn=admin,ou=groups,${cfg.baseDn}
        objectClass: posixGroup
        cn: admin
        gidNumber: 102
        ${memberLines adminUsers}
      '';

      grafanaEnabled = config.ojuny.monitoring.enable && config.ojuny.monitoring.grafana.enable;
      grafanaLdapFile = "${cfg.stateDir}/grafana-ldap.toml";

      ldapAccess = [
        "{0}to attrs=userPassword by self write by dn.exact=\"cn=admin,${cfg.baseDn}\" write by anonymous auth by * none"
        "{1}to dn.subtree=\"ou=people,${cfg.baseDn}\" attrs=uid,cn,sn,mail,uidNumber,gidNumber,homeDirectory,loginShell by anonymous read by * read"
        "{2}to dn.subtree=\"ou=groups,${cfg.baseDn}\" by anonymous read by * read"
        "{3}to * by dn.exact=\"cn=admin,${cfg.baseDn}\" manage by * none"
      ];
    in
    {
      options.ojuny.ldap = {
        port = lib.mkOption {
          type = lib.types.port;
          default = 3893;
          description = "Loopback LDAP listener port.";
        };

        baseDn = lib.mkOption {
          type = lib.types.str;
          default = "dc=ojuny,dc=lan";
          description = "LDAP base DN and database suffix.";
        };

        stateDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/ldap";
          description = "Directory for the generated LDAP bind credential and service client configuration.";
        };
      };

      config = {
        assertions = [
          {
            assertion = builtins.match "dc=[a-zA-Z0-9-]+,dc=[a-zA-Z0-9-]+" cfg.baseDn != null;
            message = "ojuny.ldap.baseDn must look like dc=example,dc=lan.";
          }
        ];

        warnings = lib.optional (usableUsers == { }) ''
          LDAP is enabled, but no normal account has a usable password. The directory will have no users until one is set on the Users page.
        '';

        services.openldap = {
          enable = true;
          urlList = [ "ldap://127.0.0.1:${toString cfg.port}/" ];

          settings = {
            attrs.olcLogLevel = [ "stats" ];
            children = {
              "cn=schema".includes = [
                "${pkgs.openldap}/etc/schema/core.ldif"
                "${pkgs.openldap}/etc/schema/cosine.ldif"
                "${pkgs.openldap}/etc/schema/inetorgperson.ldif"
                "${pkgs.openldap}/etc/schema/nis.ldif"
                memberOfSchema
              ];

              "olcDatabase={-1}frontend" = {
                attrs = {
                  objectClass = "olcDatabaseConfig";
                  olcDatabase = "{-1}frontend";
                };
              };

              "olcDatabase={0}config" = {
                attrs = {
                  objectClass = "olcDatabaseConfig";
                  olcDatabase = "{0}config";
                  olcAccess = [ "{0}to * by * none" ];
                };
              };

              "olcDatabase={1}mdb" = {
                attrs = {
                  objectClass = [
                    "olcDatabaseConfig"
                    "olcMdbConfig"
                  ];
                  olcDatabase = "{1}mdb";
                  olcDbDirectory = "/var/lib/openldap/ldap";
                  olcSuffix = cfg.baseDn;
                  olcRootDN = "cn=admin,${cfg.baseDn}";
                  olcRootPW = {
                    path = "${cfg.stateDir}/root-pw-hash";
                  };
                  olcDbIndex = [
                    "objectClass eq"
                    "cn pres,eq"
                    "uid pres,eq"
                    "mail pres,eq"
                    "memberUid eq"
                  ];
                  olcAccess = ldapAccess;
                };
              };
            };
          };

          declarativeContents.${cfg.baseDn} = ldif;
        };

        users.groups.ldap-clients = { };
        users.users.${config.ojuny.primaryUser}.extraGroups = [ "ldap-clients" ];

        systemd.services.ojuny-ldap-secrets = {
          description = "Generate the LDAP bind credential and client configuration";
          wantedBy = [ "multi-user.target" ];
          before = [ "openldap.service" ] ++ lib.optional grafanaEnabled "grafana.service";
          after = [ "systemd-tmpfiles-setup.service" ];
          path = [
            pkgs.coreutils
            pkgs.gnugrep
            pkgs.gnused
            pkgs.openssl
            pkgs.systemd
          ];
          serviceConfig = {
            Type = "oneshot";
            # Must re-run whenever this script changes, so regenerated client
            # configuration is never left stale after a switch.
            RemainAfterExit = false;
            UMask = "0077";
            ExecStartPost = "${pkgs.systemd}/bin/systemctl --no-block try-restart openldap.service";
          };
          script = ''
            set -eu
            state_dir=${lib.escapeShellArg cfg.stateDir}
            install -d -m 0711 "$state_dir"

            password_file="$state_dir/admin-password"
            if [ ! -s "$password_file" ]; then
              printf 'LDAP_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 24)" > "$password_file"
            fi
            if ! grep -q '^LDAP_ADMIN_PASSWORD=' "$password_file"; then
              printf 'LDAP_ADMIN_PASSWORD=%s\n' "$(cat "$password_file")" > "$password_file"
            fi
            chown root:ldap-clients "$password_file"
            chmod 0640 "$password_file"

            password="$(sed -n 's/^LDAP_ADMIN_PASSWORD=//p' "$password_file")"
            hash_file="$state_dir/root-pw-hash"
            printf '{CRYPT}%s' "$(openssl passwd -6 "$password")" > "$hash_file"
            chown openldap:openldap "$hash_file"
            chmod 0440 "$hash_file"

            ${lib.optionalString grafanaEnabled ''
              grafana_file=${lib.escapeShellArg grafanaLdapFile}
              cat > "$grafana_file" <<EOF
              [[servers]]
              host = "127.0.0.1"
              port = ${toString cfg.port}
              use_ssl = false
              start_tls = false
              bind_dn = "cn=admin,${cfg.baseDn}"
              bind_password = "$password"
              search_filter = "(uid=%s)"
              search_base_dns = ["ou=people,${cfg.baseDn}"]
              group_search_base_dns = ["ou=groups,${cfg.baseDn}"]
              group_search_filter = "(memberUid=%s)"
              group_search_filter_user_attribute = "uid"

              [servers.attributes]
              username = "uid"
              name = "cn"
              email = "mail"

              [[servers.group_mappings]]
              group_dn = "cn=admins,ou=groups,${cfg.baseDn}"
              org_role = "Admin"

              [[servers.group_mappings]]
              group_dn = "cn=users,ou=groups,${cfg.baseDn}"
              org_role = "Viewer"
            EOF
              chown grafana:grafana "$grafana_file"
              chmod 0400 "$grafana_file"
            ''}
          '';
        };

        systemd.services.openldap = {
          requires = [ "ojuny-ldap-secrets.service" ];
          after = [ "ojuny-ldap-secrets.service" ];
        };
      };
    };
}
