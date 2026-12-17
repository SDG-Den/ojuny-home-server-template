{ ... }:

{
  flake.modules.nixos.system-hydra-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.build.hydra;
      admin = config.ojuny.primaryUser;

      activeJobsets = lib.filter (jobset: jobset.name != "" && jobset.flake != "") cfg.jobsets;

      flakeWithBranch =
        jobset:
        if jobset.branch == "" then
          jobset.flake
        else
          "${jobset.flake}${if lib.hasInfix "?" jobset.flake then "&" else "?"}ref=${jobset.branch}";

      jobsets = lib.listToAttrs (
        map (
          jobset:
          lib.nameValuePair jobset.name {
            enabled = if jobset.enabled then 1 else 0;
            type = 1;
            flake = flakeWithBranch jobset;
            description = "Ojuny Home Server CI for ${jobset.name}";
            checkinterval = jobset.checkinterval;
            schedulingshares = jobset.schedulingshares;
            emailoverride = "";
            keepnr = jobset.keepnr;
          }
        ) activeJobsets
      );

      jobsetsJson = pkgs.writeText "ojuny-home-server-jobsets.json" (builtins.toJSON jobsets);

      hydraPackage = config.services.hydra.package;
      postgresqlPackage = config.services.postgresql.package;

      hydraUrl =
        if cfg.expose == "proxy" then
          "http://hydra.${config.networking.hostName}.${config.ojuny.domain}"
        else
          "http://${config.ojuny.network.address}:${toString cfg.port}";
    in
    {
      options.ojuny.build.hydra = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run Hydra on this host.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 3000;
          description = "Hydra web port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "hydra";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        expose = lib.mkOption {
          type = lib.types.enum [
            "direct"
            "proxy"
          ];
          default = "proxy";
          description = "Expose Hydra directly or through the reverse proxy.";
        };

        adminPasswordHash = lib.mkOption {
          type = lib.types.str;
          default = "!";
          description = "Argon2id hash for the Hydra administrator. A locked value is the default.";
        };

        maxJobs = lib.mkOption {
          type = lib.types.ints.unsigned;
          default = 0;
          description = "Cap on concurrent builder jobs. Zero uses dynamic PSI scheduling.";
        };

        maxOutputSize = lib.mkOption {
          type = lib.types.ints.unsigned;
          default = 0;
          description = "Per-output NAR size limit in bytes. Zero disables the cap.";
        };

        minimumDiskFree = lib.mkOption {
          type = lib.types.ints.unsigned;
          default = 20;
          description = "Stop the queue runner below this many GiB free.";
        };

        minimumDiskFreeEvaluator = lib.mkOption {
          type = lib.types.ints.unsigned;
          default = 10;
          description = "Stop the evaluator below this many GiB free.";
        };

        useSubstitutes = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Allow Hydra to use substitutes.";
        };

        jobsets = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                name = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Jobset name.";
                };

                flake = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Flake reference or Git URL.";
                };

                branch = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Optional branch or ref. Empty uses the flake default.";
                };

                checkinterval = lib.mkOption {
                  type = lib.types.int;
                  default = 300;
                  description = "Seconds between evaluations.";
                };

                enabled = lib.mkOption {
                  type = lib.types.bool;
                  default = true;
                  description = "Enable the jobset.";
                };

                schedulingshares = lib.mkOption {
                  type = lib.types.int;
                  default = 100;
                  description = "Hydra scheduling shares.";
                };

                keepnr = lib.mkOption {
                  type = lib.types.int;
                  default = 3;
                  description = "Number of evaluations to keep.";
                };
              };
            }
          );
          default = [
            {
              name = "ojuny-template";
              flake = "github:ojuny-project/ojuny-template";
              branch = "";
              checkinterval = 300;
              enabled = true;
              schedulingshares = 100;
              keepnr = 3;
            }
          ];
          description = "Hydra jobsets. Replace the default flake to test a fork. Set branch for a multi-branch fork; empty uses the flake default.";
        };
      };

      config = {
        assertions = [
          {
            assertion = !cfg.enable || lib.length (lib.unique (map (jobset: jobset.name) activeJobsets)) == lib.length activeJobsets;
          message = "Hydra jobset names must be unique.";
        }
        {
          assertion = !cfg.enable || cfg.expose != "proxy" || config.ojuny.proxy.enable;
          message = "ojuny.build.hydra.expose = \"proxy\" requires the reverse proxy to be enabled.";
        }
      ];

      warnings = lib.optional (lib.length activeJobsets != lib.length cfg.jobsets) "Ignoring incomplete Hydra jobset rows; each jobset needs both a name and a flake.";

      services.hydra = lib.mkIf cfg.enable {
        enable = true;
        hydraURL = hydraUrl;
        notificationSender = "hydra@${config.networking.hostName}";
        port = cfg.port;
        listenHost = if cfg.expose == "proxy" then "127.0.0.1" else "0.0.0.0";
        useSubstitutes = cfg.useSubstitutes;
        minimumDiskFree = cfg.minimumDiskFree;
        minimumDiskFreeEvaluator = cfg.minimumDiskFreeEvaluator;

        queueRunner.settings = {
          maxOutputSize = cfg.maxOutputSize;
          machineFreeFn = if cfg.maxJobs > 0 then "DynamicWithMaxJobLimit" else "Dynamic";
        };
      };

      services.hydra-builder = lib.mkIf cfg.enable {
        enable = true;
        queueRunnerAddr = "http://[::1]:${toString config.services.hydra.queueRunner.grpc.port}";
        settings = {
          buildCores = 0;
          maxJobs = lib.mkIf (cfg.maxJobs > 0) cfg.maxJobs;
        };
      };

      ojuny.services.hydra = lib.mkIf cfg.enable {
        enable = true;
        displayName = "Hydra";
        description = "Nix build server";
        port = cfg.port;
        protocol = "http";
        hostName = cfg.hostName;
        expose = cfg.expose;
        dashboard.category = "Build";
      };

      systemd.services.ojuny-hydra-jobsets = lib.mkIf cfg.enable {
        description = "Upsert the Ojuny Hydra project and declarative jobsets";
        after = [
          "hydra-init.service"
          "hydra-server.service"
          "postgresql.service"
        ];
        requires = [
          "hydra-init.service"
          "postgresql.service"
        ];
        wantedBy = [ "multi-user.target" ];
        path = [
          pkgs.coreutils
          pkgs.nix
          hydraPackage
          postgresqlPackage
        ];
        serviceConfig = {
          Type = "oneshot";
          User = "hydra";
          Group = "hydra";
        };
        script = ''
          set -eu
          hash='${cfg.adminPasswordHash}'

          if ! hydra-create-user "${admin}" --password-hash "$hash" --role admin; then
            echo "warning: could not create or update the Hydra administrator" >&2
          fi

          psql -d hydra -v ON_ERROR_STOP=1 -c "
            INSERT INTO Projects (name, displayName, description, enabled, hidden, owner)
            VALUES ('ojuny', 'Ojuny', 'Ojuny Home Server', 1, 0, '${admin}')
            ON CONFLICT (name) DO UPDATE SET
              displayName = EXCLUDED.displayName,
              description = EXCLUDED.description,
              enabled = 1,
              hidden = 0,
              owner = EXCLUDED.owner;
          "

          hydra-prepare-declarative-jobset ojuny ${jobsetsJson}
        '';
      };

      systemd.timers.ojuny-hydra-jobsets = lib.mkIf cfg.enable {
        description = "Refresh the Ojuny Hydra jobsets daily";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "daily";
          Persistent = true;
        };
      };
      };
    };
}
