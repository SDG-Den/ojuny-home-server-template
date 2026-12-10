/*
  @menu
  displayname = "Rescan";
  icon = "view-refresh-symbolic";
  order = 70;
  description = "Retry media that was never queued";
  category = "06-Media";
*/

{ self, ... }:

{
  flake.modules.nixos.media-rescan =
    { ... }:
    {
      imports = [ self.modules.nixos.media-rescan-backend ];

      config = {
        # @option widget = "switch"; label = "Enable rescan"; group = "Rescan"; description = "Periodically re-search monitored media that is missing on disk.";
        ojuny.media.rescan.enable = true;

        # @option widget = "text"; label = "Interval"; group = "Rescan"; description = "Delay between rescan passes, in systemd time syntax (for example 6h or 1d).";
        ojuny.media.rescan.interval = "6h";

        # @option widget = "spin"; label = "Searches per pass"; group = "Rescan"; min = 1; max = 50;
        ojuny.media.rescan.maxSearches = 5;
      };
    };
}
