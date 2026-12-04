/*
  @menu
  displayname = "Backup retention";
  icon = "edit-delete-symbolic";
  order = 40;
  description = "Snapshot retention counts";
  category = "08-Backup";
*/

{ ... }:

{
  flake.modules.nixos.system-backup-retention =
    { config, ... }:
    {
      config = {
        # @option widget = "spin"; label = "Keep last"; group = "Retention"; min = 0;
        ojuny.backup.retention.keepLast = 0;

        # @option widget = "spin"; label = "Keep daily"; group = "Retention"; min = 0;
        ojuny.backup.retention.keepDaily = 7;

        # @option widget = "spin"; label = "Keep weekly"; group = "Retention"; min = 0;
        ojuny.backup.retention.keepWeekly = 4;

        # @option widget = "spin"; label = "Keep monthly"; group = "Retention"; min = 0;
        ojuny.backup.retention.keepMonthly = 6;

        # @option widget = "spin"; label = "Keep yearly"; group = "Retention"; min = 0;
        ojuny.backup.retention.keepYearly = 0;
      };
    };
}
