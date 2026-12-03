/*
  @menu
  displayname = "Reverse proxy";
  icon = "network-workgroup-symbolic";
  order = 50;
  description = "Caddy virtual hosts generated from enabled services";
  category = "05-Network";
*/

{ self, ... }:

{
  flake.modules.nixos.system-proxy =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-proxy-backend ];

      config = {
        # @option widget = "switch"; label = "Enable reverse proxy"; group = "Proxy";
        ojuny.proxy.enable = false;

        # @option widget = "text"; label = "Domain"; group = "Proxy";
        ojuny.proxy.domain = "lan";

        # @option widget = "switch"; label = "Open firewall"; group = "Proxy";
        ojuny.proxy.openFirewall = true;
      };
    };
}
