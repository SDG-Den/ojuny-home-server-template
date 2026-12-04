/*
  @menu
  displayname = "Backup";
  icon = "document-save-symbolic";
  order = 10;
  description = "Server-side restic backups and database dumps. The restic patch runs on client devices and backs up their /home to this server; this page backs up the server's own data.";
  category = "08-Backup";
*/

{ self, ... }:

{
  flake.modules.nixos.system-backup =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-backup-backend ];

      config = {
        # @option widget = "switch"; label = "Enable backups"; group = "Backup";
        ojuny.backup.enable = false;

        # @option widget = "text"; label = "Snapshot tag"; group = "Backup"; advanced = true;
        ojuny.backup.tag = "ojuny-server";

        # @option widget = "list"; label = "Paths"; itemLabel = "Path"; addLabel = "Add path"; group = "Scope";
        ojuny.backup.paths = [
          "/etc"
          "/var/lib/ojuny"
        ];

        # @option widget = "list"; label = "Excludes"; itemLabel = "Pattern"; addLabel = "Add pattern"; group = "Scope"; advanced = true;
        ojuny.backup.exclude = [
          "/var/lib/ojuny/restic"
          "**/.cache"
        ];

        # @option widget = "switch"; label = "Dump databases"; group = "Databases";
        ojuny.backup.databaseDumps = true;

        # @option widget = "text"; label = "Dump directory"; group = "Databases"; advanced = true;
        ojuny.backup.dumpDir = "/var/lib/ojuny/backup/dumps";
      };
    };
}
