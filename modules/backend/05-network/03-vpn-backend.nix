{ ... }:

{
  flake.modules.nixos.system-vpn-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.vpn;
      ldap = config.ojuny.ldap;
      stateDir = "/var/lib/ojuny/wg-portal";
      internalHost = "${cfg.hostName}.${config.networking.hostName}.${config.ojuny.domain}";
    in
    {
      options.ojuny.vpn = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run the WireGuard portal with directory login.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "vpn";
          description = "Subdomain label for the portal.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8888;
          description = "Portal web port, bound to loopback.";
        };

        interface = lib.mkOption {
          type = lib.types.str;
          default = "wg0";
          description = "WireGuard interface name trusted for VPN clients.";
        };

        address = lib.mkOption {
          type = lib.types.str;
          default = "10.44.0.1/24";
          description = "Address of the WireGuard interface. Peers get addresses from the same network.";
        };

        externalHost = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Public hostname or address clients use as endpoint. Empty leaves it to the portal.";
        };

        additionalAllowedIPs = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Comma separated networks clients may also route through the VPN, for example 192.168.2.0/24 or 0.0.0.0/0.";
        };

        autoEndpoint = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Detect the public address for the client endpoint when externalHost is empty.";
        };

        listenPort = lib.mkOption {
          type = lib.types.port;
          default = 51820;
          description = "WireGuard UDP port opened in the firewall.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the WireGuard UDP port.";
        };
      };

      config = lib.mkIf cfg.enable {
        boot.kernelModules = [ "wireguard" ];

        virtualisation.docker.enable = true;
        virtualisation.oci-containers.backend = "docker";
        virtualisation.oci-containers.containers.wg-portal = {
          image = "wgportal/wg-portal:v2";
          # Host networking so the portal manages the host's WireGuard
          # interface; NET_ADMIN is what configuring it needs.
          extraOptions = [
            "--cap-add=NET_ADMIN"
            "--network=host"
          ];
          volumes = [
            "${stateDir}:/app/config"
            "${stateDir}/data:/app/data"
            "/etc/wireguard:/etc/wireguard"
          ];
        };

        systemd.tmpfiles.rules = [
          "d ${stateDir} 0700 root root -"
          "d ${stateDir}/data 0700 root root -"
        ];

        # The container reads its configuration only at startup, so it has to
        # start after the config is generated and restart when it changes.
        systemd.services."docker-wg-portal" = {
          after = [ "ojuny-vpn-secrets.service" ];
          wants = [ "ojuny-vpn-secrets.service" ];
          restartTriggers = [ "${stateDir}/config.yml" ];
        };

        systemd.services.ojuny-vpn-secrets = {
          description = "Generate the WireGuard portal configuration";
          wantedBy = [ "multi-user.target" ];
          before = [ "docker-wg-portal.service" ];
          after = [ "ojuny-ldap-secrets.service" ];
          requires = [ "ojuny-ldap-secrets.service" ];
          path = [
            pkgs.coreutils
            pkgs.openssl
            pkgs.gnugrep
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = false;
            UMask = "0077";
          };
          script = ''
            set -eu
            state_dir=${lib.escapeShellArg stateDir}
            admin_file="$state_dir/admin.env"
            touch "$admin_file"
            chmod 0600 "$admin_file"
            if ! grep -q '^WG_PORTAL_ADMIN_PASSWORD=' "$admin_file"; then
              printf 'WG_PORTAL_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 16)" >> "$admin_file"
            fi
            if ! grep -q '^WG_PORTAL_API_TOKEN=' "$admin_file"; then
              printf 'WG_PORTAL_API_TOKEN=%s\n' "$(openssl rand -hex 24)" >> "$admin_file"
            fi
            set -a
            . "$admin_file"
            set +a
            ldap_password="$(cut -d= -f2- ${lib.escapeShellArg "${ldap.stateDir}/admin-password"})"
            session_secret="$(openssl rand -hex 16)"
            csrf_secret="$(openssl rand -hex 16)"
            cat > "$state_dir/config.yml" <<EOF
            core:
              admin_user: admin
              admin_password: "$WG_PORTAL_ADMIN_PASSWORD"
              admin_api_token: "$WG_PORTAL_API_TOKEN"
              self_provisioning_allowed: true
              create_default_peer_on_login: true
              create_default_peer_on_user_creation: true
            web:
              listening_address: "127.0.0.1:${toString cfg.port}"
              external_url: "http://${internalHost}"
              session_secret: "$session_secret"
              csrf_secret: "$csrf_secret"
            database:
              type: sqlite
              dsn: /app/data/wg-portal.sqlite
            statistics:
              listening_address: "127.0.0.1:8788"
            auth:
              ldap:
                - provider_name: Ojuny
                  url: ldap://127.0.0.1:${toString ldap.port}
                  bind_user: cn=admin,${ldap.baseDn}
                  bind_pass: "$ldap_password"
                  base_dn: ou=people,${ldap.baseDn}
                  login_filter: (&(objectClass=inetOrgPerson)(uid={{login_identifier}}))
                  admin_group: cn=admins,ou=groups,${ldap.baseDn}
                  sync_filter: (objectClass=inetOrgPerson)
                  registration_enabled: true
                  field_map:
                    user_identifier: uid
                    email: mail
                    firstname: cn
                    lastname: sn
                    memberof: ojunyMemberOf
            EOF
            chmod 0600 "$state_dir/config.yml"
          '';
        };

        systemd.services.ojuny-vpn-provision = {
          description = "Provision the WireGuard portal interface";
          after = [
            "docker-wg-portal.service"
            "ojuny-vpn-secrets.service"
          ];
          wants = [ "docker-wg-portal.service" ];
          path = [ pkgs.python3 ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            Restart = "on-failure";
            RestartSec = "30s";
          };
          unitConfig = {
            StartLimitBurst = 10;
            StartLimitIntervalSec = 600;
          };
          environment = {
            PORTAL_PORT = toString cfg.port;
            ADMIN_FILE = "${stateDir}/admin.env";
            DATABASE_FILE = "${stateDir}/data/wg-portal.sqlite";
            INTERFACE = cfg.interface;
            ADDRESS = cfg.address;
            LISTEN_PORT = toString cfg.listenPort;
            # Peers may also route the server's own address, so the proxy
            # entrypoint (and every web page behind it) is reachable.
            ALLOWED_IPS = lib.concatStringsSep "," (
              lib.optional (config.ojuny.network.address != "") "${config.ojuny.network.address}/32"
              ++ lib.filter (value: value != "") (
                lib.splitString "," (lib.replaceStrings [ " " ] [ "" ] cfg.additionalAllowedIPs)
              )
            );
            EXTERNAL_HOST = cfg.externalHost;
            AUTO_ENDPOINT = if cfg.autoEndpoint then "1" else "0";
            LOCAL_ADDRESS = config.ojuny.network.address;
          };
          script = "${pkgs.python3}/bin/python3 ${./vpn-provision.py}";
        };

        # Timer-driven so a pending VPN setup never fails a system switch;
        # the service retries on its own schedule.
        systemd.timers.ojuny-vpn-provision = {
          description = "Retry provisioning the WireGuard portal interface";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "2min";
            OnUnitActiveSec = "30min";
          };
        };

        ojuny.services.vpn = {
          enable = true;
          displayName = "VPN";
          description = "WireGuard VPN portal";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          expose = "proxy";
          dashboard.category = "Network";
        };

        networking.firewall = {
          allowedUDPPorts = lib.optional cfg.openFirewall cfg.listenPort;
          trustedInterfaces = [ cfg.interface ];
        };
      };
    };
}
