/*
  @menu
  displayname = "Web panel";
  icon = "web-browser-symbolic";
  order = 20;
  description = "nix-web-gui listener, PAM access and flake path";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-webui =
    { config, lib, ... }:
    {
      imports = [
        inputs.nix-web-gui.nixosModules.default
        self.modules.nixos.system-webui-backend
      ];

      config = {
        # @option widget = "switch"; label = "Web panel"; group = "Panel";
        ojuny.webui.enable = true;

        # @option widget = "text"; label = "Listen address"; group = "Panel"; advanced = true;
        ojuny.webui.listenAddress = "0.0.0.0";

        # @option widget = "spin"; label = "Port"; group = "Panel"; min = 1; max = 65535;
        ojuny.webui.port = 8787;

        # @option widget = "switch"; label = "Open firewall"; group = "Panel";
        ojuny.webui.openFirewall = true;

        # @option widget = "list"; label = "Allowed groups"; itemLabel = "Group"; addLabel = "Add group"; group = "Access";
        ojuny.webui.allowedGroups = [ "wheel" ];

        # @option widget = "text"; label = "Flake path"; group = "Paths"; advanced = true; nullable = true; description = "Empty uses ojuny.repoPath.";
        ojuny.webui.flakePath = null;

        # @option widget = "text"; label = "Startup page"; group = "Panel"; advanced = true; nullable = true;
        ojuny.webui.startupPage = null;

        services.nix-web-gui = {
          enable = config.ojuny.webui.enable;
          withOjunyWidgets = true;
          listenAddress = config.ojuny.webui.listenAddress;
          port = config.ojuny.webui.port;
          openFirewall = config.ojuny.webui.openFirewall;
          allowRemote =
            config.ojuny.webui.listenAddress != "127.0.0.1"
            && config.ojuny.webui.listenAddress != "::1";
          allowedGroups = config.ojuny.webui.allowedGroups;
          flakePath =
            if config.ojuny.webui.flakePath != null then
              config.ojuny.webui.flakePath
            else if lib.hasPrefix "/" config.ojuny.repoPath then
              config.ojuny.repoPath
            else
              "${config.users.users.${config.ojuny.primaryUser}.home}/${config.ojuny.repoPath}";
          startupPage = config.ojuny.webui.startupPage;
        };
      };
    };
}
