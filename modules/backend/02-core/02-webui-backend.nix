{ ... }:

{
  flake.modules.nixos.system-webui-backend =
    { config, lib, ... }:
    {
      options.ojuny.webui = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run the nix-web-gui settings server.";
        };

        listenAddress = lib.mkOption {
          type = lib.types.str;
          default = "0.0.0.0";
          description = "Address the web panel listens on.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8787;
          description = "Web panel port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "webui";
          description = "Subdomain label for the panel. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for the panel. When set, the reverse proxy serves it with TLS.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the web panel port in the firewall.";
        };

        allowedGroups = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ "wheel" ];
          description = "System groups allowed to sign in to the panel.";
        };

        flakePath = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Flake directory offered to the panel. Empty uses ojuny.repoPath.";
        };

        startupPage = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional page selected after the flake opens.";
        };
      };

      config = lib.mkIf config.ojuny.webui.enable {
        ojuny.services.webui = {
          enable = true;
          displayName = "Web panel";
          description = "Settings and service control panel.";
          port = config.ojuny.webui.port;
          protocol = "http";
          hostName = config.ojuny.webui.hostName;
          publicHost = config.ojuny.webui.publicHost;
          expose = "proxy";
          proxy.enable = true;
          dns.enable = true;
          dashboard = {
            enable = true;
            category = "System";
            icon = "web-browser-symbolic";
          };
          health = {
            enable = true;
            path = "/";
          };
        };

        environment.etc."nix-settings-gui/integration.json".text = builtins.toJSON {
          rebuild_command = "sudo ojuny rebuild";
          environment_reload_command = "";
          show_splash_on_reload = false;
          splash_start_command = "";
          splash_end_command = "";
        };
      };
    };
}
