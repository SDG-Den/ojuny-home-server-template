/*
  @menu
  displayname = "Shows";
  icon = "video-television-symbolic";
  order = 30;
  description = "Sonarr TV show management";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-shows =
    { config, ... }:
    {
      imports = [ self.modules.nixos.media-shows-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Sonarr"; group = "Sonarr";
        ojuny.media.shows.enable = false;

        # @option widget = "spin"; label = "Sonarr port"; group = "Sonarr"; min = 1; max = 65535;
        ojuny.media.shows.port = 8989;

        # @option widget = "text"; label = "Sonarr subdomain"; group = "Sonarr"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.shows.hostName = "sonarr";
      };
    };
}
