/*
  @menu
  displayname = "Manual";
  icon = "help-browser-symbolic";
  order = 70;
  description = "Home server and Ojuny manuals";
  category = "02-Core";
*/

{ self, ... }:

{
  flake.modules.nixos.system-manual =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-manual-backend ];

      config = {
        # @option widget = "switch"; label = "Manual"; group = "Manual"; description = "Serve the template manual and the upstream Ojuny manual as a web page.";
        ojuny.manual.enable = true;

        # @option widget = "spin"; label = "Port"; group = "Manual"; min = 1; max = 65535; description = "Manual web server port.";
        ojuny.manual.port = 8083;

        # @option widget = "text"; label = "Subdomain"; group = "Manual"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.manual.hostName = "manual";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname for the manual. Public TLS uses the reverse proxy certificate.";
        ojuny.manual.publicHost = null;
      };
    };
}
