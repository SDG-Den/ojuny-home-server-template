{ ... }:

{
  flake.modules.nixos.system-extra-daemons-backend =
    { config, lib, ... }:
    {
      options.ojuny.extraDaemons = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              enable = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Enable this service.";
              };

              description = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Service description.";
              };

              command = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Shell command run by the service.";
              };

              user = lib.mkOption {
                type = lib.types.str;
                default = "root";
                description = "User to run the service as.";
              };

              group = lib.mkOption {
                type = lib.types.str;
                default = "root";
                description = "Group to run the service as.";
              };

              after = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "Units this service starts after.";
              };

              wants = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                default = [ ];
                description = "Units this service wants.";
              };
            };
          }
        );
        default = { };
        description = "Extra systemd services keyed by unit name.";
      };

      config = {
        assertions = lib.mapAttrsToList (name: daemon: {
          assertion = !daemon.enable || daemon.command != "";
          message = "Extra daemon ${name} needs a command.";
        }) config.ojuny.extraDaemons;

        systemd.services = lib.mapAttrs (name: daemon: lib.mkIf daemon.enable {
          description = if daemon.description != "" then daemon.description else name;
          after = daemon.after;
          wants = daemon.wants;
          serviceConfig = {
            Type = "simple";
            User = daemon.user;
            Group = daemon.group;
            Restart = "on-failure";
          };
          script = daemon.command;
        }) config.ojuny.extraDaemons;
      };
    };
}
