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
    { config, lib, ... }:
    {
      imports = [ self.modules.nixos.system-proxy-backend ];

      options.ojuny.proxy = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Caddy and generate virtual hosts for enabled services.";
        };

        domain = lib.mkOption {
          type = lib.types.str;
          default = "lan";
          description = "Domain used for generated virtual hosts.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open HTTP and HTTPS in the firewall.";
        };
      };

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
