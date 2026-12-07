{ ... }:

{
  flake.modules.nixos.users-identity-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.identity;

      hasPublicHost = cfg.publicHost != null && cfg.publicHost != "";

      internalFqdn = "${cfg.hostName}.${config.networking.hostName}.${config.ojuny.domain}";

      publicBase =
        if hasPublicHost then
          "${if config.ojuny.proxy.tls then "https" else "http"}://${cfg.publicHost}"
        else
          null;

      publicCookieDomain =
        if hasPublicHost then
          lib.concatStringsSep "." (lib.tail (lib.splitString "." cfg.publicHost))
        else
          null;

      normalUsers = lib.filterAttrs (_: user: user.isNormalUser) config.users.users;

      usableUsers = lib.filterAttrs (
        _: user:
        user.hashedPassword != null
        && user.hashedPassword != ""
        && user.hashedPassword != "!"
        && user.hashedPassword != "*"
      ) normalUsers;

      skippedUsers = lib.subtractLists (lib.attrNames usableUsers) (lib.attrNames normalUsers);

      tlsActive = cfg.enable && hasPublicHost && config.ojuny.proxy.tls;

      active = tlsActive && usableUsers != { };

      usersFile = (pkgs.formats.yaml { }).generate "authelia-users.yml" {
        users = lib.mapAttrs' (
          name: user:
          lib.nameValuePair name {
            displayname = if user.description != "" && user.description != null then user.description else name;
            password = user.hashedPassword;
            email = "${name}@${config.networking.hostName}.${config.ojuny.domain}";
            groups = [ "users" ] ++ lib.optional (builtins.elem "wheel" user.extraGroups) "admins";
          }
        ) usableUsers;
      };

      grafanaEnabled =
        config.ojuny.monitoring.enable
        && config.ojuny.monitoring.grafana.enable
        && config.ojuny.monitoring.grafana.publicHost != null
        && config.ojuny.monitoring.grafana.publicHost != "";

      owncloudEnabled =
        config.ojuny.owncloud.enable
        && config.ojuny.owncloud.publicHost != null
        && config.ojuny.owncloud.publicHost != "";

      owncloudBase =
        if config.ojuny.owncloud.publicHost != null && config.ojuny.owncloud.publicHost != "" then
          "${if config.ojuny.proxy.tls then "https" else "http"}://${config.ojuny.owncloud.publicHost}"
        else
          "http://${config.ojuny.owncloud.hostName}.${config.networking.hostName}.${config.ojuny.domain}";

      ocisClient = {
        client_id = "ocis";
        client_name = "ownCloud Infinite Scale";
        client_secret = "";
        public = true;
        redirect_uris = [
          "${owncloudBase}/"
          "${owncloudBase}/oidc-callback.html"
          "${owncloudBase}/oidc-silent-redirect.html"
          "${owncloudBase}/apps/openidconnect/redirect"
        ];
        scopes = [
          "openid"
          "offline_access"
          "groups"
          "profile"
          "email"
        ];
        grant_types = [
          "authorization_code"
          "refresh_token"
        ];
        response_types = [ "code" ];
        authorization_policy = if cfg.twoFactor then "two_factor" else "one_factor";
        require_pkce = true;
        pkce_challenge_method = "S256";
        token_endpoint_auth_method = "none";
        access_token_signed_response_alg = "none";
        userinfo_signed_response_alg = "none";
        lifespan = "ocis";
      };

      grafanaRedirects =
        lib.optional grafanaEnabled
          "http://${config.ojuny.monitoring.grafana.hostName}.${config.networking.hostName}.${config.ojuny.domain}/login/generic_oauth"
        ++ lib.optional (
          grafanaEnabled
          && config.ojuny.monitoring.grafana.publicHost != null
          && config.ojuny.monitoring.grafana.publicHost != ""
        )
          "${if config.ojuny.proxy.tls then "https" else "http"}://${config.ojuny.monitoring.grafana.publicHost}/login/generic_oauth";

      oidcClientTemplate = pkgs.writeText "authelia-clients-template.json" (
        builtins.toJSON {
          identity_providers.oidc.clients =
            lib.optional grafanaEnabled {
              client_id = "grafana";
              client_name = "Grafana";
              client_secret = "__OJUNY_CLIENT_SECRET__";
              public = false;
              redirect_uris = grafanaRedirects;
              scopes = [
                "openid"
                "profile"
                "email"
                "groups"
              ];
              grant_types = [ "authorization_code" ];
              response_types = [ "code" ];
              authorization_policy = if cfg.twoFactor then "two_factor" else "one_factor";
              consent_mode = "pre-configured";
              pre_configured_consent_duration = "1 week";
            }
            ++ lib.optional owncloudEnabled ocisClient;
        }
      );

      clientsFile = "${cfg.stateDir}/authelia/clients.yml";
      grafanaSecretFile = "${cfg.secretsDir}/oauth2-grafana";
    in
    {
      options.ojuny.identity = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run Authelia for public HTTPS single sign-on. Authelia refuses plain HTTP; LAN-only installs use the LDAP bridge instead.";
        };

        tlsActive = lib.mkOption {
          type = lib.types.bool;
          readOnly = true;
          default = tlsActive;
          description = "Whether identity is enabled and a public FQDN with TLS is configured. Authelia refuses plain HTTP.";
        };

        active = lib.mkOption {
          type = lib.types.bool;
          readOnly = true;
          default = active;
          description = "Whether identity is enabled, a public FQDN with TLS is configured, and at least one normal account has a usable password. This gates service OIDC clients.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "auth";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for the account portal. The reverse proxy serves it with the public TLS certificate.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 9091;
          description = "Authelia listener port on loopback.";
        };

        twoFactor = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Require TOTP or WebAuthn in addition to the account password.";
        };

        stateDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/identity";
          description = "Directory for generated identity secrets and OIDC client configuration.";
        };

        secretsDir = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          default = "${cfg.stateDir}/secrets";
          description = "Directory for generated identity secrets.";
        };

        baseUrl = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          default =
            if hasPublicHost then
              publicBase
            else
              "http://${internalFqdn}";
          description = "Base URL of the account portal used by OIDC clients.";
        };
      };

      config = lib.mkMerge [
        {
          assertions = [
            {
              assertion = !cfg.enable || config.ojuny.proxy.enable;
              message = "Identity requires the reverse proxy. Enable the proxy page first.";
            }
          ];

          warnings =
            lib.optional (cfg.enable && skippedUsers != [ ]) ''
              Identity is enabled, but these users have no usable hashedPassword and are not available to Authelia: ${lib.concatStringsSep ", " skippedUsers}.
            ''
            ++ lib.optional (cfg.enable && usableUsers == { }) ''
              Identity is enabled, but no normal account has a usable password yet. The account portal will have no users until one is set on the Users page.
            ''
            ++ lib.optional (cfg.enable && !tlsActive) ''
              Identity is enabled, but Authelia requires a public FQDN with TLS. Set Public FQDN on the Identity page and enable public TLS; until then services keep local accounts.
            '';
        }

        (lib.mkIf tlsActive {
          environment.etc."ojuny/authelia/users.yml".source = usersFile;

        services.authelia.instances.main = {
          enable = true;

          secrets = {
            jwtSecretFile = "${cfg.secretsDir}/jwt";
            storageEncryptionKeyFile = "${cfg.secretsDir}/storage";
            sessionSecretFile = "${cfg.secretsDir}/session";
            oidcHmacSecretFile = "${cfg.secretsDir}/oidc-hmac";
            oidcIssuerPrivateKeyFile = "${cfg.secretsDir}/oidc-key";
          };

          settingsFiles = [ clientsFile ];

          settings = {
            theme = "dark";
            default_2fa_method = if cfg.twoFactor then "webauthn" else "";
            server.address = "tcp://127.0.0.1:${toString cfg.port}";

            log = {
              level = "info";
              format = "text";
            };

            authentication_backend = {
              file = {
                path = "/etc/ojuny/authelia/users.yml";
                watch = false;
                password = {
                  algorithm = "sha2crypt";
                  sha2crypt.variant = "sha512";
                };
              };
              password_reset.disable = true;
            };

            access_control.default_policy = if cfg.twoFactor then "two_factor" else "one_factor";

            session = {
              name = "authelia_session";
              expiration = "1h";
              inactivity = "5m";
              remember_me = "1M";
              cookies = lib.optional hasPublicHost {
                domain = publicCookieDomain;
                authelia_url = publicBase;
              };
            };

            storage.local.path = "/var/lib/authelia-main/db.sqlite3";
            notifier.filesystem.filename = "/var/lib/authelia-main/notifications.txt";

            identity_providers.oidc = {
              enable_client_debug_messages = false;
              enforce_pkce = "public_clients_only";

              lifespans.custom.ocis = {
                access_token = "2 days";
                refresh_token = "3 days";
              };

              cors = {
                endpoints = [
                  "authorization"
                  "token"
                  "revocation"
                  "introspection"
                  "userinfo"
                ];
                allowed_origins_from_client_redirect_uris = true;
              };
            };
          };
        };

        systemd.services.ojuny-identity-secrets = {
          description = "Generate Authelia secrets and OIDC client credentials";
          wantedBy = [ "multi-user.target" ];
          before = [ "authelia-main.service" ] ++ lib.optional grafanaEnabled "grafana.service";
          after = [ "systemd-tmpfiles-setup.service" ];
          path = [
            pkgs.coreutils
            pkgs.gnused
            pkgs.jq
            pkgs.openssl
            pkgs.authelia
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            UMask = "0077";
          };
          script = ''
            set -eu
            state_dir=${lib.escapeShellArg cfg.stateDir}
            secrets_dir=${lib.escapeShellArg cfg.secretsDir}
            authelia_dir=${lib.escapeShellArg (builtins.dirOf clientsFile)}
            install -d -m 0711 "$state_dir" "$secrets_dir" "$authelia_dir"

            generate() {
              file="$1"
              if [ ! -s "$file" ]; then
                openssl rand -hex 32 > "$file"
              fi
              chmod 0600 "$file"
              chown root:root "$file"
            }

            generate "$secrets_dir/jwt"
            generate "$secrets_dir/storage"
            generate "$secrets_dir/session"
            generate "$secrets_dir/oidc-hmac"

            if [ ! -s "$secrets_dir/oidc-key" ]; then
              openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$secrets_dir/oidc-key" 2>/dev/null
            fi
            chmod 0600 "$secrets_dir/oidc-key"
            chown root:root "$secrets_dir/oidc-key"

            ${lib.optionalString grafanaEnabled ''
              oauth_file=${lib.escapeShellArg grafanaSecretFile}
              if [ ! -s "$oauth_file" ]; then
                openssl rand -hex 32 > "$oauth_file"
              fi
              chown grafana:grafana "$oauth_file"
              chmod 0400 "$oauth_file"

              secret="$(cat "$oauth_file")"
              digest="$(authelia crypto hash generate pbkdf2 --variant sha512 --password "$secret" | sed -n 's/^Digest: //p')"
              [ -n "$digest" ] || {
                echo "failed to hash the Grafana OIDC client secret" >&2
                exit 1
              }

              tmp=${lib.escapeShellArg (clientsFile + ".tmp")}
              jq --arg digest "$digest" \
                '(.identity_providers.oidc.clients[] | select(.client_id == "grafana") | .client_secret) = $digest' \
                ${oidcClientTemplate} > "$tmp"
              install -o authelia-main -g authelia-main -m 0400 "$tmp" ${lib.escapeShellArg clientsFile}
              rm -f "$tmp"
            ''}
            ${lib.optionalString (!grafanaEnabled) ''
              install -o authelia-main -g authelia-main -m 0400 ${oidcClientTemplate} ${lib.escapeShellArg clientsFile}
            ''}
          '';
        };

        systemd.services.authelia-main = {
          requires = [ "ojuny-identity-secrets.service" ];
          after = [ "ojuny-identity-secrets.service" ];
        };

        ojuny.services.authelia = {
          enable = true;
          displayName = "Accounts";
          description = "Single sign-on and account portal";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          publicHost = cfg.publicHost;
          expose = "proxy";
          proxy.localOnly = true;
          dashboard.category = "Identity";
          health.path = "/api/health";
        };

          ojuny.backup.paths = lib.mkAfter [ "/var/lib/authelia-main" ];
        })
      ];
    };
}
