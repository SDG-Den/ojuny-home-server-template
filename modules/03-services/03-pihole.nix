/*
  @menu
  displayname = "Pi-hole";
  icon = "network-server-symbolic";
  order = 30;
  description = "Internal ad-blocking DNS. dnsmasq stays the LAN DNS server and forwards to Pi-hole when enabled. Print the web password with ojuny-pihole-password; rotate it with ojuny-pihole-rotate-password.";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-pihole =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-pihole-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Pi-hole"; group = "Pi-hole";
        ojuny.pihole.enable = false;

        # @option widget = "text"; label = "Image"; group = "Pi-hole"; advanced = true;
        ojuny.pihole.image = "pihole/pihole:latest";

        # @option widget = "spin"; label = "Internal DNS port"; group = "Pi-hole"; min = 1; max = 65535; advanced = true;
        ojuny.pihole.dnsPort = 5335;

        # @option widget = "spin"; label = "Web port"; group = "Pi-hole"; min = 1; max = 65535; description = "Pi-hole web UI port.";
        ojuny.pihole.webPort = 8081;

        # @option widget = "text"; label = "Subdomain"; group = "Pi-hole"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.pihole.hostName = "pihole";

        # @option widget = "dropdown"; label = "Exposure"; group = "Pi-hole"; choices = [ "proxy" "direct" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.pihole.expose = "proxy";

        # @option widget = "text"; label = "Data directory"; group = "Pi-hole"; advanced = true;
        ojuny.pihole.dataDir = "/var/lib/ojuny/pihole";

        # @option widget = "text"; label = "Password env file"; group = "Pi-hole"; advanced = true; description = "File containing FTLCONF_webserver_api_password=... Print it with ojuny-pihole-password. Generated when missing.";
        ojuny.pihole.passwordFile = "/var/lib/ojuny/pihole/pihole.env";

        # @option widget = "switch"; label = "Generate password"; group = "Pi-hole"; description = "Generate a random web password when the file is missing. Disable when you supply the file yourself.";
        ojuny.pihole.generatePassword = true;
      };
    };
}
