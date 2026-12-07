{ ... }:

{
  flake.modules.nixos.system-owncloud-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.owncloud;
      configDirPath = if cfg.configDir != null then cfg.configDir else "${cfg.stateDir}/config";
      secretsFile = if cfg.secretsFile != "" then cfg.secretsFile else "${cfg.stateDir}/secrets/ocis.env";
      address = if cfg.expose == "proxy" then "127.0.0.1" else "0.0.0.0";
      url =
        if cfg.publicHost != null && cfg.publicHost != "" then
          "${if config.ojuny.proxy.tls then "https" else "http"}://${cfg.publicHost}"
        else if cfg.expose == "proxy" then
          "http://${cfg.hostName}.${config.networking.hostName}.${config.ojuny.domain}"
        else
          "http://${config.ojuny.network.address}:${toString cfg.port}";

      identityEnabled = config.ojuny.identity.enable;
      identityBase = config.ojuny.identity.baseUrl;
      plainHttp = cfg.publicHost == null || cfg.publicHost == "";
    in
    {
      options.ojuny.owncloud = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run ownCloud Infinite Scale.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 9200;
          description = "ownCloud web port.";
        };

        expose = lib.mkOption {
          type = lib.types.enum [
            "direct"
            "proxy"
          ];
          default = "proxy";
          description = "Expose ownCloud directly or through the reverse proxy.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for ownCloud. When set, the reverse proxy serves it with TLS and OCIS uses it as its public URL.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "cloud";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        stateDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/ocis";
          description = "ownCloud data directory. Point this at a mounted disk or share to offload it.";
        };

        configDir = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Directory containing ocis.yaml. Empty uses <stateDir>/config.";
        };

        environmentFile = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional environment file for additional secrets.";
        };

        generateConfig = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Generate ocis.yaml and the admin password when the config is missing. The password is written to <stateDir>/secrets/ocis-admin-password.";
        };

        generateSecrets = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Generate OCIS_JWT_SECRET and COLLABORATION_WOPI_SECRET when the secrets file is missing.";
        };

        secretsFile = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Secrets environment file. Empty uses <stateDir>/secrets/ocis.env.";
        };
      };

      config = {
        assertions = [
          {
            assertion = !cfg.enable || cfg.expose != "proxy" || config.ojuny.proxy.enable;
          message = "ojuny.owncloud.expose = \"proxy\" requires the reverse proxy to be enabled.";
        }
        {
          assertion = !cfg.enable || cfg.generateSecrets || cfg.environmentFile != null;
          message = "ownCloud needs generated secrets or an environment file.";
        }
        {
          assertion = !cfg.enable || !plainHttp || identityEnabled;
          message = "ownCloud over plain HTTP needs identity (Authelia); the embedded IDP requires HTTPS. Set a publicHost with TLS or enable identity.";
        }
      ];

      nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "ocis_5-bin" ];

      services.ocis = lib.mkIf cfg.enable {
        enable = true;
        address = address;
        port = cfg.port;
        stateDir = cfg.stateDir;
        url = url;
        configDir = cfg.configDir;
        environmentFile = cfg.environmentFile;
        environment =
          {
            PROXY_TLS = "false";
            NOTIFICATIONS_SMTP_SENDER = "ocis@${config.networking.hostName}.${config.ojuny.domain}";
          }
          // lib.optionalAttrs identityEnabled {
            OCIS_EXCLUDE_RUN_SERVICES = "idp";
            OCIS_INSECURE = if plainHttp then "true" else "false";
            OCIS_OIDC_ISSUER = identityBase;
            OCIS_OIDC_CLIENT_ID = "ocis";
            WEB_OIDC_CLIENT_ID = "ocis";
            WEB_OIDC_AUTHORITY = identityBase;
            WEB_OIDC_METADATA_URL = "${identityBase}/.well-known/openid-configuration";
            WEB_OIDC_SCOPE = "openid profile email groups offline_access";
            PROXY_OIDC_ISSUER = identityBase;
            PROXY_OIDC_INSECURE = if plainHttp then "true" else "false";
            PROXY_OIDC_REWRITE_WELLKNOWN = "true";
            PROXY_OIDC_ACCESS_TOKEN_VERIFY_METHOD = "none";
            PROXY_OIDC_SKIP_USER_INFO = "false";
            PROXY_AUTOPROVISION_ACCOUNTS = "true";
            PROXY_AUTOPROVISION_CLAIM_USERNAME = "preferred_username";
            PROXY_AUTOPROVISION_CLAIM_EMAIL = "email";
            PROXY_AUTOPROVISION_CLAIM_DISPLAYNAME = "name";
            PROXY_AUTOPROVISION_CLAIM_GROUPS = "groups";
            PROXY_ENABLE_BASIC_AUTH = "true";
            GRAPH_ASSIGN_DEFAULT_USER_ROLE = "false";
            GRAPH_USERNAME_MATCH = "none";
            GRAPH_LDAP_SERVER_WRITE_ENABLED = "true";
          };
      };

      systemd.tmpfiles.rules = lib.mkIf cfg.enable [
        "d ${cfg.stateDir} 0700 ocis ocis -"
        "d ${configDirPath} 0700 ocis ocis -"
        "d ${builtins.dirOf secretsFile} 0700 ocis ocis -"
      ];

      systemd.services.ocis-init = lib.mkIf (cfg.enable && cfg.generateConfig) {
        description = "Initialize ownCloud config";
        wantedBy = [ "multi-user.target" ];
        before = [ "ocis.service" ];
        path = [
          pkgs.coreutils
          pkgs.openssl
        ];
        serviceConfig = {
          Type = "oneshot";
          User = "ocis";
          Group = "ocis";
          UMask = "0077";
        };
        script = ''
          set -eu
          config_dir=${lib.escapeShellArg configDirPath}
          config=${lib.escapeShellArg "${configDirPath}/ocis.yaml"}
          admin_file=${lib.escapeShellArg "${cfg.stateDir}/secrets/ocis-admin-password"}
          if [ ! -f "$config" ]; then
            install -d -m 0700 "$config_dir" "$(dirname "$admin_file")"
            if [ -d "$config" ]; then
              rmdir "$config" || {
                echo "remove the stale directory $config and rerun ocis-init" >&2
                exit 1
              }
            fi
            if [ ! -f "$admin_file" ]; then
              printf '%s\n' "$(openssl rand -hex 16)" > "$admin_file"
              chmod 0600 "$admin_file"
            fi
            ${lib.getExe config.services.ocis.package} init \
              --config-path "$config_dir" \
              --admin-password "$(cat "$admin_file")" \
              --insecure true
          fi
        '';
      };

      systemd.services.ocis = lib.mkIf cfg.enable {
        requires =
          lib.optional cfg.generateConfig "ocis-init.service"
          ++ lib.optional cfg.generateSecrets "ocis-secrets.service";
        after =
          lib.optional cfg.generateConfig "ocis-init.service"
          ++ lib.optional cfg.generateSecrets "ocis-secrets.service";
        serviceConfig.EnvironmentFile = lib.optional cfg.generateSecrets secretsFile;
      };

      systemd.services.ocis-secrets = lib.mkIf (cfg.enable && cfg.generateSecrets) {
        description = "Generate ownCloud secrets";
        wantedBy = [ "multi-user.target" ];
        before = [ "ocis.service" ];
        path = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.gnused
          pkgs.openssl
        ];
        serviceConfig = {
          Type = "oneshot";
          User = "ocis";
          Group = "ocis";
          UMask = "0077";
        };
        script = ''
          set -eu
          file=${lib.escapeShellArg secretsFile}
          install -d -m 0700 "$(dirname "$file")"
          touch "$file"
          chmod 0600 "$file"
          if ! grep -q '^OCIS_JWT_SECRET=' "$file"; then
            printf 'OCIS_JWT_SECRET=%s\n' "$(openssl rand -hex 32)" >> "$file"
          fi
          if ! grep -q '^OCIS_TRANSFER_SECRET=' "$file"; then
            printf 'OCIS_TRANSFER_SECRET=%s\n' "$(openssl rand -hex 32)" >> "$file"
          fi
          if ! grep -q '^OCIS_MACHINE_AUTH_API_KEY=' "$file"; then
            printf 'OCIS_MACHINE_AUTH_API_KEY=%s\n' "$(openssl rand -hex 32)" >> "$file"
          fi
          if ! grep -q '^OCIS_SYSTEM_USER_ID=' "$file"; then
            printf 'OCIS_SYSTEM_USER_ID=%s\n' "$(cat /proc/sys/kernel/random/uuid)" >> "$file"
          fi
          if ! grep -q '^OCIS_SYSTEM_USER_API_KEY=' "$file"; then
            printf 'OCIS_SYSTEM_USER_API_KEY=%s\n' "$(openssl rand -hex 32)" >> "$file"
          fi
          mount_id="$(sed -n 's/^STORAGE_USERS_MOUNT_ID=//p' "$file" | head -n1)"
          if [ -z "$mount_id" ]; then
            mount_id="$(cat /proc/sys/kernel/random/uuid)"
            printf 'STORAGE_USERS_MOUNT_ID=%s\n' "$mount_id" >> "$file"
          fi
          if ! grep -q '^GATEWAY_STORAGE_USERS_MOUNT_ID=' "$file"; then
            printf 'GATEWAY_STORAGE_USERS_MOUNT_ID=%s\n' "$mount_id" >> "$file"
          fi
          if ! grep -q '^COLLABORATION_WOPI_SECRET=' "$file"; then
            printf 'COLLABORATION_WOPI_SECRET=%s\n' "$(openssl rand -hex 32)" >> "$file"
          fi
        '';
      };

      systemd.services.ojuny-ocis-rotate-secrets = lib.mkIf (cfg.enable && cfg.generateSecrets) {
        description = "Rotate ownCloud generated secrets";
        path = [
          pkgs.coreutils
          pkgs.gnugrep
          pkgs.openssl
          pkgs.systemd
        ];
        serviceConfig = {
          Type = "oneshot";
          UMask = "0077";
        };
        script = ''
          set -eu
          file=${lib.escapeShellArg secretsFile}
          dir="$(dirname "$file")"
          tmp="$file.tmp"
          install -d -o ocis -g ocis -m 0700 "$dir"
          if [ -f "$file" ]; then
            grep -v -E '^(OCIS_JWT_SECRET|OCIS_TRANSFER_SECRET|OCIS_MACHINE_AUTH_API_KEY|COLLABORATION_WOPI_SECRET)=' "$file" > "$tmp" || true
          else
            : > "$tmp"
          fi
          printf 'OCIS_JWT_SECRET=%s\n' "$(openssl rand -hex 32)" >> "$tmp"
          printf 'OCIS_TRANSFER_SECRET=%s\n' "$(openssl rand -hex 32)" >> "$tmp"
          printf 'OCIS_MACHINE_AUTH_API_KEY=%s\n' "$(openssl rand -hex 32)" >> "$tmp"
          printf 'COLLABORATION_WOPI_SECRET=%s\n' "$(openssl rand -hex 32)" >> "$tmp"
          install -o ocis -g ocis -m 0600 "$tmp" "$file"
          rm -f "$tmp"
          systemctl restart ocis.service
          systemctl restart ocis-collaboration.service 2>/dev/null || true
        '';
      };

      environment.systemPackages = lib.mkIf (cfg.enable && cfg.generateSecrets) [
        (pkgs.writeShellScriptBin "ojuny-ocis-rotate-secrets" ''
          set -euo pipefail
          if [ "$(id -u)" -ne 0 ]; then
            exec sudo systemctl start ojuny-ocis-rotate-secrets.service
          fi
          exec systemctl start ojuny-ocis-rotate-secrets.service
        '')
      ];

      ojuny.services.ocis = lib.mkIf cfg.enable {
        enable = true;
        displayName = "ownCloud";
        description = "ownCloud Infinite Scale";
        port = cfg.port;
        protocol = "http";
        hostName = cfg.hostName;
        publicHost = cfg.publicHost;
        expose = cfg.expose;
        dashboard.category = "Services";
      };

        ojuny.backup.paths = lib.mkAfter (lib.optional cfg.enable cfg.stateDir);
      };
    };
}
