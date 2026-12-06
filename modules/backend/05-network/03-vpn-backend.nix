{ ... }:

{
  flake.modules.nixos.system-vpn-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.vpn;

      peers = map (
        peer:
        {
          inherit (peer) publicKey;
          allowedIPs = lib.filter (value: value != "") (lib.splitString " " peer.allowedIPs);
        }
        // lib.optionalAttrs (peer.endpoint != "") { inherit (peer) endpoint; }
        // lib.optionalAttrs (peer.persistentKeepalive > 0) {
          inherit (peer) persistentKeepalive;
        }
      ) cfg.peers;
    in
    {
      options.ojuny.vpn = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run the WireGuard server.";
        };

        interface = lib.mkOption {
          type = lib.types.str;
          default = "wg0";
          description = "WireGuard interface name.";
        };

        address = lib.mkOption {
          type = lib.types.str;
          default = "10.44.0.1/24";
          description = "Server address and prefix.";
        };

        listenPort = lib.mkOption {
          type = lib.types.port;
          default = 51820;
          description = "WireGuard UDP port. Forward this port on the router if remote access is required.";
        };

        privateKeyFile = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/wireguard/private.key";
          description = "WireGuard private key file. Generated when missing. Keep it outside the flake.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the WireGuard UDP port.";
        };

        trustInterface = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Treat the WireGuard interface as trusted so clients can reach services.";
        };

        peers = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                publicKey = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Client public key.";
                };

                allowedIPs = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Space-separated client addresses.";
                };

                endpoint = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Optional client endpoint.";
                };

                persistentKeepalive = lib.mkOption {
                  type = lib.types.int;
                  default = 25;
                  description = "Keepalive interval in seconds. Zero disables it.";
                };
              };
            }
          );
          default = [ ];
          description = "WireGuard peers.";
        };
      };

      config = {
        systemd.tmpfiles.rules = lib.mkIf cfg.enable [
          "d /var/lib/ojuny/wireguard 0700 root root -"
        ];

        systemd.services.ojuny-wireguard-key = lib.mkIf cfg.enable {
          description = "Generate the WireGuard server key";
          wantedBy = [ "multi-user.target" ];
          before = [ "wireguard-${cfg.interface}.service" ];
          path = [
            pkgs.coreutils
            pkgs.wireguard-tools
          ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            UMask = "0077";
          };
          script = ''
            set -eu
            key=${lib.escapeShellArg cfg.privateKeyFile}
            dir="$(dirname "$key")"
            install -d -m 0700 "$dir"
            if [ ! -s "$key" ]; then
              ${pkgs.wireguard-tools}/bin/wg genkey > "$key"
            fi
            chmod 0600 "$key"
            ${pkgs.wireguard-tools}/bin/wg pubkey < "$key" > "$dir/public.key"
            chmod 0644 "$dir/public.key"
          '';
        };

        environment.systemPackages = lib.mkIf cfg.enable [
          (pkgs.writeShellScriptBin "ojuny-wireguard-pubkey" ''
            ${pkgs.coreutils}/bin/cat ${lib.escapeShellArg "${builtins.dirOf cfg.privateKeyFile}/public.key"}
          '')
        ];

      networking.wireguard.interfaces.${cfg.interface} = lib.mkIf cfg.enable {
        ips = [ cfg.address ];
        listenPort = cfg.listenPort;
        privateKeyFile = cfg.privateKeyFile;
        peers = peers;
      };

        networking.firewall = lib.mkIf cfg.enable {
          allowedUDPPorts = lib.optional cfg.openFirewall cfg.listenPort;
          trustedInterfaces = lib.optional cfg.trustInterface cfg.interface;
        };
      };
    };
}
