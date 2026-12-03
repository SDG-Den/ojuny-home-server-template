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
      options.ojuny.databases.postgresql = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run PostgreSQL.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 5432;
          description = "PostgreSQL port.";
        };

        databases = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Databases to create. Each database also creates a same-name PostgreSQL user with ownership.";
        };
      };

      options.ojuny.databases.mysql = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run MariaDB.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 3306;
          description = "MariaDB port.";
        };

        databases = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Databases to create. Each database also creates a same-name MariaDB user with full privileges on it.";
        };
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

      services.postgresql = lib.mkIf postgresql.enable {
        enable = true;
        settings.port = postgresql.port;
        ensureDatabases = postgresql.databases;
        ensureUsers = postgresqlUsers;
      };

      services.mysql = lib.mkIf mysql.enable {
        enable = true;
        package = pkgs.mariadb;
        settings.mysqld.port = mysql.port;
        ensureDatabases = mysql.databases;
        ensureUsers = mysqlUsers;
      };
      };
    };
}
