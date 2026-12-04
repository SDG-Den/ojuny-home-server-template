{ ... }:

{
  flake.modules.nixos.system-webui-backend =
    { lib, ... }:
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
    };
}
