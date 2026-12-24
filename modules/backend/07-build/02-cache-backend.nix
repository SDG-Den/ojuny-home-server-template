{ ... }:

{
  flake.modules.nixos.system-cache-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.build.cache;
      hydra = config.ojuny.build.hydra;
      nixServe = hydra.enable && !cfg.enable;
    in
    {
      options.ojuny.build.cache = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run nix-cache-discovery on this host.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 5055;
          description = "Cache and discovery port.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the cache port to the LAN.";
        };

        receiveOnly = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Advertise no-cache so other devices do not use this host as a cache, while this host still uses other caches.";
        };

        nixServePort = lib.mkOption {
          type = lib.types.port;
          default = 5000;
          description = "nix-serve-ng port used when Hydra is enabled and nix-cache-discovery is off.";
        };

        discovery = {
          auto = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = "Use the connected subnet for discovery and the client allowlist.";
          };

          ranges = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Explicit discovery ranges when automatic mode is off.";
          };

          interval = lib.mkOption {
            type = lib.types.ints.positive;
            default = 60;
            description = "Seconds between discovery scans.";
          };
        };
      };

      config = {
        services.nix-cache-discovery = lib.mkIf cfg.enable {
        enable = true;
        port = cfg.port;
        openFirewall = cfg.openFirewall;
        receive-only = cfg.receiveOnly;
        exclusive = true;
        priority = 30;
        fallbackSubstituters = [
          "https://cache.nixos.org"
          "https://nix-cache.duxlabs.dev"
        ];
        verifyFallbackSignatures = true;
        discovery = {
          auto = cfg.discovery.auto;
          ranges = cfg.discovery.ranges;
          interval = cfg.discovery.interval;
        };
      };

      services.nix-serve = lib.mkIf nixServe {
        enable = true;
        package = pkgs.nix-serve-ng;
        port = cfg.nixServePort;
        openFirewall = false;
      };

        networking.firewall.interfaces.${config.ojuny.network.interface}.allowedTCPPorts =
          lib.mkIf (nixServe && cfg.openFirewall) [ cfg.nixServePort ];
      };
    };
}
