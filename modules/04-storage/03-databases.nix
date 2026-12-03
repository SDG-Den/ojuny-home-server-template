/*
  @menu
  displayname = "Databases";
  icon = "database-symbolic";
  order = 30;
  description = "Shared PostgreSQL and MariaDB instances";
  category = "04-Storage";
*/

{ self, ... }:

{
  flake.modules.nixos.system-databases =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-databases-backend ];

      config = {
        # @option widget = "switch"; label = "Enable PostgreSQL"; group = "PostgreSQL";
        ojuny.databases.postgresql.enable = false;

        # @option widget = "spin"; label = "PostgreSQL port"; group = "PostgreSQL"; min = 1; max = 65535; advanced = true;
        ojuny.databases.postgresql.port = 5432;

        # @option widget = "list"; label = "PostgreSQL databases"; itemLabel = "Database"; addLabel = "Add database"; group = "PostgreSQL";
        ojuny.databases.postgresql.databases = [ ];

        # @option widget = "switch"; label = "Enable MariaDB"; group = "MariaDB";
        ojuny.databases.mysql.enable = false;

        # @option widget = "spin"; label = "MariaDB port"; group = "MariaDB"; min = 1; max = 65535; advanced = true;
        ojuny.databases.mysql.port = 3306;

        # @option widget = "list"; label = "MariaDB databases"; itemLabel = "Database"; addLabel = "Add database"; group = "MariaDB";
        ojuny.databases.mysql.databases = [ ];
      };
    };
}
