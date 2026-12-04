/*
  @menu
  displayname = "Databases";
  icon = "database-symbolic";
  order = 30;
  description = "Manage databases in the always-running shared PostgreSQL and MariaDB instances";
  category = "04-Storage";
*/

{ self, ... }:

{
  flake.modules.nixos.system-databases =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-databases-backend ];

      config = {
        # @option widget = "list"; label = "PostgreSQL databases"; itemLabel = "Database"; addLabel = "Add database"; group = "PostgreSQL"; description = "Each database also creates a same-name PostgreSQL user with ownership.";
        ojuny.databases.postgresql.databases = [ ];

        # @option widget = "list"; label = "MariaDB databases"; itemLabel = "Database"; addLabel = "Add database"; group = "MariaDB"; description = "Each database also creates a same-name MariaDB user with full privileges on it.";
        ojuny.databases.mysql.databases = [ ];
      };
    };
}
