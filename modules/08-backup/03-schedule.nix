/*
  @menu
  displayname = "Backup schedule";
  icon = "appointment-new-symbolic";
  order = 30;
  description = "When restic runs";
  category = "08-Backup";
*/

{ ... }:

{
  flake.modules.nixos.system-backup-schedule =
    { config, ... }:
    {
      config = {
        # @option widget = "dropdown"; label = "Schedule"; group = "Schedule"; choices = [ "hourly" "daily" "weekly" "monthly" ];
        ojuny.backup.schedule = "daily";

        # @option widget = "text"; label = "Random delay"; group = "Schedule"; advanced = true;
        ojuny.backup.randomizedDelaySec = "15m";
      };
    };
}
