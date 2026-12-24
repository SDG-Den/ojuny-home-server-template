/*
  @menu
  displayname = "Cache";
  icon = "folder-download-symbolic";
  order = 20;
  description = "LAN binary cache. nix-cache-discovery wins when enabled; otherwise Hydra enables nix-serve-ng.";
  category = "07-Build";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-cache =
    { config, ... }:
    {
      imports = [
        inputs.nix-cache-discovery.nixosModules.default
        self.modules.nixos.system-cache-backend
      ];

      config = {
        # @option widget = "switch"; label = "Enable cache"; group = "Cache";
        ojuny.build.cache.enable = false;

        # @option widget = "spin"; label = "Port"; group = "Cache"; min = 1; max = 65535;
        ojuny.build.cache.port = 5055;

        # @option widget = "switch"; label = "Open firewall"; group = "Cache";
        ojuny.build.cache.openFirewall = true;

        # @option widget = "switch"; label = "Receive only"; group = "Cache"; description = "Advertise no-cache so other devices do not use this host as a cache, while this host still uses other caches.";
        ojuny.build.cache.receiveOnly = false;

        # @option widget = "spin"; label = "nix-serve port"; group = "Cache"; min = 1; max = 65535; advanced = true;
        ojuny.build.cache.nixServePort = 5000;

        # @option widget = "switch"; label = "Automatic discovery"; group = "Discovery";
        ojuny.build.cache.discovery.auto = true;

        # @option widget = "list"; label = "Discovery ranges"; itemLabel = "CIDR"; addLabel = "Add range"; group = "Discovery"; visibleWhen.path = "ojuny.build.cache.discovery.auto"; visibleWhen.equals = false;
        ojuny.build.cache.discovery.ranges = [ ];

        # @option widget = "spin"; label = "Discovery interval"; group = "Discovery"; min = 1; max = 3600; unit = "s";
        ojuny.build.cache.discovery.interval = 60;
      };
    };
}
