{ ... }:

{
  flake.modules.nixos.users-service-accounts-backend =
    { lib, ... }:
    {
      options.ojuny.serviceAccounts = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              description = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Account description.";
              };

              home = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Home directory. Empty uses /var/lib/<name>.";
              };
            };
          }
        );
        default = { };
        description = "Service accounts. They are system users with no login shell.";
      };
    };
}
