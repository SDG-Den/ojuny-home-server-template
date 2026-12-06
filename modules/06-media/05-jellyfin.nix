/*
  @menu
  displayname = "Jellyfin";
  icon = "applications-multimedia-symbolic";
  order = 50;
  description = "Jellyfin media server and Seerr";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-jellyfin =
    { config, ... }:
    {
      imports = [ self.modules.nixos.media-jellyfin-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Jellyfin"; group = "Jellyfin";
        ojuny.media.jellyfin.enable = false;

        # @option widget = "switch"; label = "Hardware transcoding"; group = "Jellyfin";
        ojuny.media.jellyfin.hardwareAcceleration = false;

        # @option widget = "dropdown"; label = "Hardware type"; group = "Jellyfin"; choices = [ "none" "amf" "qsv" "nvenc" "v4l2m2m" "vaapi" "rkmpp" ]; visibleWhen.path = "ojuny.media.jellyfin.hardwareAcceleration"; visibleWhen.equals = true;
        ojuny.media.jellyfin.hardwareType = "none";

        # @option widget = "text"; label = "Hardware device"; group = "Jellyfin"; advanced = true; visibleWhen.path = "ojuny.media.jellyfin.hardwareAcceleration"; visibleWhen.equals = true;
        ojuny.media.jellyfin.hardwareDevice = "";

        # @option widget = "text"; label = "Jellyfin subdomain"; group = "Jellyfin"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.jellyfin.hostName = "jellyfin";

        # @option widget = "switch"; label = "Enable Seerr"; group = "Seerr";
        ojuny.media.jellyfin.seerr.enable = false;

        # @option widget = "spin"; label = "Seerr port"; group = "Seerr"; min = 1; max = 65535;
        ojuny.media.jellyfin.seerr.port = 5056;

        # @option widget = "text"; label = "Seerr subdomain"; group = "Seerr"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.media.jellyfin.seerr.hostName = "seerr";

        # @option widget = "text"; label = "Seerr image"; group = "Seerr"; advanced = true;
        ojuny.media.jellyfin.seerr.image = "ghcr.io/seerr-team/seerr:latest";
      };
    };
}
