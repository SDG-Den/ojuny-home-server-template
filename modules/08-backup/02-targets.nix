/*
  @menu
  displayname = "Backup targets";
  icon = "folder-remote-symbolic";
  order = 20;
  description = "Restic repositories, disks and network shares. Enable the client server so the restic patch can back up /home to rest:http://<server>:<port>/.";
  category = "08-Backup";
*/

{ self, ... }:

{
  flake.modules.nixos.system-backup-targets =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-backup-clients-backend ];

      config = {
        # @option widget = "switch"; label = "Client backup server"; group = "Client backups"; description = "Run a restic REST server for client /home backups. Point the client restic patch at rest:http://<server>:<port>/.";
        ojuny.backup.clients.enable = false;

        # @option widget = "text"; label = "Repository directory"; group = "Client backups"; description = "Use a path on a mounted disk or share to offload client backups.";
        ojuny.backup.clients.dataDir = "/var/lib/ojuny/restic-clients";

        # @option widget = "spin"; label = "Port"; group = "Client backups"; min = 1; max = 65535;
        ojuny.backup.clients.port = 8000;

        # @option widget = "switch"; label = "Open firewall"; group = "Client backups";
        ojuny.backup.clients.openFirewall = true;

        # @option widget = "switch"; label = "Append only"; group = "Client backups"; advanced = true; description = "Keep off while the client restic patch runs forget --prune.";
        ojuny.backup.clients.appendOnly = false;

        # @option widget = "switch"; label = "Private repositories"; group = "Client backups"; advanced = true;
        ojuny.backup.clients.privateRepos = false;

        # @option widget = "text"; label = "htpasswd file"; group = "Client backups"; advanced = true; nullable = true; description = "Optional REST authentication file. Put credentials in the client repository URL.";
        ojuny.backup.clients.htpasswdFile = null;

        # @option widget = "table-list"; label = "Targets"; columns = [ "name" "repository" "passwordFile" "enable" ]; columnTypes = [ "str" "str" "str" "bool" ]; addLabel = "Add target"; group = "Targets"; description = "Repository can be a local path on a mounted disk or a restic URL. The password file is generated when missing.";
        ojuny.backup.targets = [
          {
            name = "local";
            repository = "/var/lib/ojuny/restic";
            passwordFile = "/var/lib/ojuny/restic-password";
            enable = true;
          }
        ];
      };
    };
}
