/*
  @menu
  displayname = "Music";
  icon = "audio-x-generic-symbolic";
  order = 40;
  description = "Lidarr music management";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-music =
    { config, ... }:
    {
      imports = [ self.modules.nixos.media-music-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Lidarr"; group = "Lidarr";
        ojuny.media.music.enable = false;

        # @option widget = "spin"; label = "Lidarr port"; group = "Lidarr"; min = 1; max = 65535;
        ojuny.media.music.port = 8686;

        # @option widget = "text"; label = "Lidarr subdomain"; group = "Lidarr"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.music.hostName = "lidarr";
      };
    };
}
