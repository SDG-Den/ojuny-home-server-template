/*
  @menu
  displayname = "Nextcloud";
  icon = "folder-remote-symbolic";
  order = 10;
  description = "Files, WebDAV, calendars, contacts and Collabora documents";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-nextcloud =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-nextcloud-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Nextcloud"; group = "Nextcloud"; description = "Run Nextcloud with files, WebDAV, calendars, contacts and document editing.";
        ojuny.nextcloud.enable = false;

        # @option widget = "text"; label = "Subdomain"; group = "Nextcloud"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.nextcloud.hostName = "cloud";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname. The reverse proxy serves it with the public TLS certificate.";
        ojuny.nextcloud.publicHost = null;

        # @option widget = "spin"; label = "Port"; group = "Nextcloud"; min = 1; max = 65535; advanced = true; description = "Loopback port used by Nextcloud's internal nginx.";
        ojuny.nextcloud.port = 8085;

        # @option widget = "text"; label = "Maximum upload"; group = "Nextcloud"; advanced = true; description = "Maximum upload size.";
        ojuny.nextcloud.maxUploadSize = "16G";
      };
    };
}
