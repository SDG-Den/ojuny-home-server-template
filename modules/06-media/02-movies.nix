/*
  @menu
  displayname = "Movies";
  icon = "video-x-generic-symbolic";
  order = 20;
  description = "Radarr movie management";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-movies =
    { config, ... }:
    {
      imports = [ self.modules.nixos.media-movies-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Radarr"; group = "Radarr";
        ojuny.media.movies.enable = false;

        # @option widget = "spin"; label = "Radarr port"; group = "Radarr"; min = 1; max = 65535;
        ojuny.media.movies.port = 7878;

        # @option widget = "text"; label = "Radarr subdomain"; group = "Radarr"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.movies.hostName = "radarr";
      };
    };
}
