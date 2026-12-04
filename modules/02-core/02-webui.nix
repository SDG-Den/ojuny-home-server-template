/*
  @menu
  displayname = "Web panel";
  icon = "web-browser-symbolic";
  order = 20;
  description = "nix-web-gui listener, internal FQDN, public FQDN, PAM access and flake path";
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
        # @option widget = "switch"; label = "Web panel"; group = "Panel"; description = "Serve the nix-web-gui settings and service control panel.";
        ojuny.webui.enable = true;

        # @option widget = "text"; label = "Listen address"; group = "Panel"; advanced = true; description = "Address the panel binds to. Keep 0.0.0.0 for direct access, or use 127.0.0.1 when only the reverse proxy should reach it.";
        ojuny.webui.listenAddress = "0.0.0.0";

        # @option widget = "spin"; label = "Port"; group = "Panel"; min = 1; max = 65535; description = "TCP port for the panel.";
        ojuny.webui.port = 8787;

        # @option widget = "text"; label = "Subdomain"; group = "Panel"; description = "Subdomain label for the internal panel FQDN: <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.webui.hostName = "webui";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname, for example panel.example.com. When set, the reverse proxy serves it with TLS. Leave empty for internal-only access.";
        ojuny.webui.publicHost = null;

        # @option widget = "switch"; label = "Open firewall"; group = "Panel"; description = "Open the panel port directly. Disable when the reverse proxy is the only intended entry point.";
        ojuny.webui.openFirewall = true;

        # @option widget = "list"; label = "Allowed groups"; itemLabel = "Group"; addLabel = "Add group"; group = "Access"; description = "System groups allowed to sign in through PAM.";
        ojuny.webui.allowedGroups = [ "wheel" ];

        # @option widget = "text"; label = "Flake path"; group = "Paths"; advanced = true; nullable = true; description = "Absolute flake path offered to the panel. Empty uses ojuny.repoPath.";
        ojuny.webui.flakePath = null;

        # @option widget = "text"; label = "Startup page"; group = "Panel"; advanced = true; nullable = true; description = "Page the panel opens after login. Empty uses the panel default.";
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
