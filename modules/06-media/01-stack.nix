/*
  @menu
  displayname = "Media stack";
  icon = "folder-videos-symbolic";
  order = 10;
  description = "Shared media paths, Prowlarr and Bazarr";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-stack =
    { config, ... }:
    {
      imports = [
        self.modules.nixos.media-stack-backend
        self.modules.nixos.media-provision-backend
      ];

      config = {
        # @option widget = "text"; label = "Media root"; group = "Paths"; description = "Library and download root. Use a mounted data disk or share.";
        ojuny.media.root = "/var/lib/ojuny/media";

        # @option widget = "text"; label = "Config root"; group = "Paths";
        ojuny.media.configRoot = "/var/lib/ojuny/media-config";

        # @option widget = "text"; label = "Downloads"; group = "Paths"; description = "Downloads root. qBittorrent writes here.";
        ojuny.media.downloadRoot = "/var/lib/ojuny/media/downloads";

        # @option widget = "dropdown"; label = "Exposure"; group = "Media"; choices = [ "proxy" "direct" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.media.expose = "proxy";

        # @option widget = "switch"; label = "Auto-integrate stack"; group = "Integration"; description = "Create root folders, add qBittorrent as the download client, connect Prowlarr, seed public indexers, and configure Jellyfin/Seerr where possible.";
        ojuny.media.integrate = true;

        # @option widget = "list"; label = "Public indexers"; itemLabel = "Indexer"; addLabel = "Add indexer"; group = "Integration"; description = "Prowlarr public indexer definition names. Credential-based indexers stay manual.";
        ojuny.media.indexers = [
          "1337x"
          "The Pirate Bay"
          "YTS"
          "EZTV"
          "TorrentGalaxy"
          "LimeTorrents"
          "Internet Archive"
          "Academic Torrents"
          "Nyaa"
        ];

        # @option widget = "switch"; label = "Prowlarr"; group = "Prowlarr";
        ojuny.media.prowlarr.enable = false;

        # @option widget = "spin"; label = "Prowlarr port"; group = "Prowlarr"; min = 1; max = 65535;
        ojuny.media.prowlarr.port = 9696;

        # @option widget = "text"; label = "Prowlarr subdomain"; group = "Prowlarr"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.prowlarr.hostName = "prowlarr";

        # @option widget = "switch"; label = "Bazarr"; group = "Bazarr";
        ojuny.media.bazarr.enable = false;

        # @option widget = "spin"; label = "Bazarr port"; group = "Bazarr"; min = 1; max = 65535;
        ojuny.media.bazarr.port = 6767;

        # @option widget = "text"; label = "Bazarr subdomain"; group = "Bazarr"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.bazarr.hostName = "bazarr";
      };
    };
}
