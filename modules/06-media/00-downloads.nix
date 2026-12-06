/*
  @menu
  displayname = "Downloads";
  icon = "folder-download-symbolic";
  order = 5;
  description = "qBittorrent download client";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-downloads =
    { config, ... }:
    {
      imports = [ self.modules.nixos.media-downloads-backend ];

      config = {
        # @option widget = "switch"; label = "qBittorrent"; group = "Downloads"; description = "Run qBittorrent as the media download client.";
        ojuny.media.downloads.enable = false;

        # @option widget = "spin"; label = "WebUI port"; group = "Downloads"; min = 1; max = 65535; description = "qBittorrent WebUI port.";
        ojuny.media.downloads.port = 8080;

        # @option widget = "text"; label = "Subdomain"; group = "Downloads"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.downloads.hostName = "qbt";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname for the qBittorrent WebUI. The proxy still restricts access to ojuny.proxy.localCidrs by default.";
        ojuny.media.downloads.publicHost = null;

        # @option widget = "text"; label = "Profile directory"; group = "Storage"; advanced = true; description = "qBittorrent profile directory.";
        ojuny.media.downloads.profileDir = "/var/lib/ojuny/qbittorrent";

        # @option widget = "text"; label = "Password file"; group = "Access"; advanced = true; description = "File containing QBITTORRENT_PASSWORD. Print or change it with ojuny-server.";
        ojuny.media.downloads.passwordFile = "/var/lib/ojuny/qbittorrent/admin.env";
      };
    };
}
