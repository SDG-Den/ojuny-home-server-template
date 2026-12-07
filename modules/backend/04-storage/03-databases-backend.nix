{ ... }:

{
  flake.modules.nixos.system-databases-backend =
    { config, lib, pkgs, ... }:
    let
      postgresql = config.ojuny.databases.postgresql;
      mysql = config.ojuny.databases.mysql;

      postgresqlUsers = map (name: {
        inherit name;
        ensureDBOwnership = true;
      }) postgresql.databases;

      mysqlUsers = map (name: {
        inherit name;
        ensurePermissions = {
          "${name}.*" = "ALL PRIVILEGES";
        };
      }) mysql.databases;
    in
    {
      options.ojuny.databases.postgresql.databases = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Databases to create. Each database also creates a same-name PostgreSQL user with ownership.";
      };

      options.ojuny.databases.mysql.databases = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Databases to create. Each database also creates a same-name MariaDB user with full privileges on it.";
      };

      config = {
        assertions =
          map (name: {
            assertion = name != "";
            message = "PostgreSQL database names must not be empty.";
          }) postgresql.databases
        ++ map (name: {
          assertion = name != "";
          message = "MariaDB database names must not be empty.";
        }) mysql.databases;

        services.postgresql = {
          enable = true;
          settings = {
            port = 5432;
            max_connections = 200;
          };
          ensureDatabases = postgresql.databases;
          ensureUsers = postgresqlUsers;
        };

        services.mysql = {
          enable = true;
          package = pkgs.mariadb;
          settings.mysqld.port = 3306;
          ensureDatabases = mysql.databases;
          ensureUsers = mysqlUsers;
        };
      };
    };
}
