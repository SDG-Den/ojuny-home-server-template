{ ... }:

{
  flake.modules.nixos.system-backup-clients-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.backup.clients;
    in
    {
      options.ojuny.backup.clients = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run a restic REST server for client /home backups.";
        };

        dataDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/restic-clients";
          description = "Directory for client repositories. Point this at a mounted disk or share to offload client backups.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8000;
          description = "Restic REST server port.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the restic REST server port.";
        };

        appendOnly = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Append-only mode. Keep this off while the client restic patch runs forget --prune.";
        };

        privateRepos = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Require the client repository URL to include the user name as a subdirectory.";
        };

        htpasswdFile = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional htpasswd file for REST authentication. Put credentials in the client repository URL.";
        };
      };

      options.ojuny.backup.targets = lib.mkOption {
        type = lib.types.listOf (
          lib.types.submodule {
            options = {
              name = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Target name.";
              };

              repository = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Restic repository path or URL. Use a mounted disk or share path to offload the backup.";
              };

              passwordFile = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Restic password file for this target.";
              };

              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Enable this target.";
              };
            };
          }
        );
        default = [
          {
            name = "local";
            repository = "/var/lib/ojuny/restic";
            passwordFile = "/var/lib/ojuny/restic-password";
            enable = true;
          }
        ];
        description = "Restic targets. Each row is one repository.";
      };

      config = {
        services.restic.server = lib.mkIf cfg.enable {
          enable = true;
          dataDir = cfg.dataDir;
          listenAddress = toString cfg.port;
          appendOnly = cfg.appendOnly;
          privateRepos = cfg.privateRepos;
        } // lib.optionalAttrs (cfg.htpasswdFile != null) {
          "htpasswd-file" = cfg.htpasswdFile;
        };

        networking.firewall = lib.mkIf (cfg.enable && cfg.openFirewall) {
          allowedTCPPorts = [ cfg.port ];
        };

        # A client repository is storage, not server data. Do not include it in
        # the server's own backup set.
        ojuny.backup.exclude = lib.mkAfter [ cfg.dataDir ];
      };
    };
}
