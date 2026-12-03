{ ... }:

{
  flake.modules.nixos.system-backup-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.backup;
      retention = cfg.retention;

      enabledTargets = lib.filter (target: target.enable) cfg.targets;

      retentionOpts =
        lib.optional (retention.keepLast > 0) "--keep-last ${toString retention.keepLast}"
        ++ lib.optional (retention.keepDaily > 0) "--keep-daily ${toString retention.keepDaily}"
        ++ lib.optional (retention.keepWeekly > 0) "--keep-weekly ${toString retention.keepWeekly}"
        ++ lib.optional (retention.keepMonthly > 0) "--keep-monthly ${toString retention.keepMonthly}"
        ++ lib.optional (retention.keepYearly > 0) "--keep-yearly ${toString retention.keepYearly}";

      paths = lib.unique (
        cfg.paths ++ lib.optional cfg.databaseDumps cfg.dumpDir
      );

      databaseDumps =
        lib.optionalString (cfg.databaseDumps && config.ojuny.databases.postgresql.enable) ''
          runuser -u postgres -- ${config.services.postgresql.package}/bin/pg_dumpall > ${cfg.dumpDir}/postgresql.sql
        ''
        + lib.optionalString (cfg.databaseDumps && config.ojuny.databases.mysql.enable) ''
          ${config.services.mysql.package}/bin/mysqldump --single-transaction --quick --all-databases > ${cfg.dumpDir}/mysql.sql
        '';

      prepareCommand = target: ''
        install -d -m 0700 ${builtins.dirOf target.passwordFile}
        if [ ! -e ${target.passwordFile} ]; then
          install -m 0600 /dev/null ${target.passwordFile}
          ${pkgs.openssl}/bin/openssl rand -base64 32 > ${target.passwordFile}
        fi
        ${lib.optionalString cfg.databaseDumps ''
          install -d -m 0700 ${cfg.dumpDir}
          ${databaseDumps}
        ''}
      '';

      backups = lib.listToAttrs (
        map (
          target:
          lib.nameValuePair target.name {
            inherit (target) repository passwordFile;
            paths = paths;
            exclude = cfg.exclude ++ lib.optional (lib.hasPrefix "/" target.repository) target.repository;
            initialize = true;
            pruneOpts = retentionOpts;
            timerConfig = {
              OnCalendar = cfg.schedule;
              Persistent = true;
              RandomizedDelaySec = cfg.randomizedDelaySec;
            };
            backupPrepareCommand = prepareCommand target;
            extraBackupArgs = [ "--tag" cfg.tag ];
          }
        ) enabledTargets
      );
    in
    {
      options.ojuny.backup = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run scheduled restic backups.";
        };

        tag = lib.mkOption {
          type = lib.types.str;
          default = "ojuny-server";
          description = "Restic snapshot tag.";
        };

        paths = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "/etc"
            "/var/lib/ojuny"
          ];
          description = "Paths included in the backup.";
        };

        exclude = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [
            "/var/lib/ojuny/restic"
            "**/.cache"
          ];
          description = "Restic exclude patterns.";
        };

        databaseDumps = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Dump PostgreSQL and MariaDB before the backup.";
        };

        dumpDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/backup/dumps";
          description = "Directory for database dumps. Included in the backup automatically.";
        };

        schedule = lib.mkOption {
          type = lib.types.str;
          default = "daily";
          description = "systemd timer calendar spec.";
        };

        randomizedDelaySec = lib.mkOption {
          type = lib.types.str;
          default = "15m";
          description = "Random delay added to the timer.";
        };

        retention = {
          keepLast = lib.mkOption {
            type = lib.types.int;
            default = 0;
            description = "Keep the last N snapshots. Zero disables this rule.";
          };

          keepDaily = lib.mkOption {
            type = lib.types.int;
            default = 7;
            description = "Keep N daily snapshots.";
          };

          keepWeekly = lib.mkOption {
            type = lib.types.int;
            default = 4;
            description = "Keep N weekly snapshots.";
          };

          keepMonthly = lib.mkOption {
            type = lib.types.int;
            default = 6;
            description = "Keep N monthly snapshots.";
          };

          keepYearly = lib.mkOption {
            type = lib.types.int;
            default = 0;
            description = "Keep N yearly snapshots. Zero disables this rule.";
          };
        };
      };

      config = {
        assertions = [
          {
            assertion = lib.length (lib.unique (map (target: target.name) cfg.targets)) == lib.length cfg.targets;
            message = "Backup target names must be unique.";
          }
        ] ++ map (target: {
          assertion = target.name != "" && target.repository != "" && target.passwordFile != "";
          message = "Every backup target needs a name, a repository and a password file.";
        }) cfg.targets;

      systemd.tmpfiles.rules = lib.optionals cfg.enable [
        "d /var/lib/ojuny 0755 root root -"
        "d ${cfg.dumpDir} 0700 root root -"
      ];

      services.restic.backups = lib.mkIf cfg.enable backups;

      systemd.services = lib.mkIf cfg.enable (
        lib.mapAttrs' (
          name: _:
          lib.nameValuePair "restic-backups-${name}" {
            path = [
              pkgs.util-linux
              pkgs.openssl
            ];
          }
        ) backups
      );
      };
    };
}
