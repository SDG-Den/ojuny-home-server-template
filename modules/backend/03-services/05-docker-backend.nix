{ ... }:

{
  flake.modules.nixos.system-docker-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.docker;
    in
    {
      options.ojuny.docker = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Enable the Docker daemon.";
        };

        enableOnBoot = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Start Docker at boot.";
        };

        addPrimaryUser = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Add the primary user to the docker group.";
        };

        autoPrune = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run docker system prune on a schedule.";
        };

        pruneDates = lib.mkOption {
          type = lib.types.str;
          default = "weekly";
          description = "systemd calendar spec for automatic pruning.";
        };

        containers = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options = {
                image = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "OCI image with tag.";
                };

                ports = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  default = [ ];
                  description = "Published ports. Prefer 127.0.0.1:host:container.";
                };

                volumes = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  default = [ ];
                  description = "Host:container or named volume mounts.";
                };

                environment = lib.mkOption {
                  type = lib.types.attrsOf lib.types.str;
                  default = { };
                  description = "Environment variables.";
                };

                autoStart = lib.mkOption {
                  type = lib.types.bool;
                  default = true;
                  description = "Start the container at boot.";
                };
              };
            }
          );
          default = { };
          description = "Declarative containers managed through virtualisation.oci-containers.";
        };
      };

      config = {
        virtualisation.docker = lib.mkIf cfg.enable {
        enable = true;
        enableOnBoot = cfg.enableOnBoot;
        autoPrune = {
          enable = cfg.autoPrune;
          dates = cfg.pruneDates;
        };
      };

      virtualisation.oci-containers.backend = lib.mkIf (cfg.enable && cfg.containers != { }) "docker";

      virtualisation.oci-containers.containers = lib.mkIf cfg.enable (
        lib.mapAttrs (
          _: container:
          {
            inherit (container) image ports volumes environment autoStart;
          }
        ) cfg.containers
      );

        users.users.${config.ojuny.primaryUser}.extraGroups = lib.mkIf (
          cfg.enable && cfg.addPrimaryUser
        ) [ "docker" ];
      };
    };
}
