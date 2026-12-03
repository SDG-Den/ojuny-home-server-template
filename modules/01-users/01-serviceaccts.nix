/*
  @menu
  displayname = "Service accounts";
  icon = "system-users-symbolic";
  order = 20;
  description = "Non-login accounts used by services";
  category = "01-Users";
*/

{ ... }:

{
  flake.modules.nixos.users-service-accounts =
    { config, lib, pkgs, ... }:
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

      config = {
        # @option widget = "table-attrset"; label = "Service accounts"; columns = [ "description" "home" ]; group = "Accounts"; description = "Key each row by the service account name.";
        ojuny.serviceAccounts = { };

        users.groups = lib.mapAttrs' (name: _: lib.nameValuePair name { }) config.ojuny.serviceAccounts;

        users.users = lib.mapAttrs (name: account: {
          isSystemUser = true;
          group = name;
          description = account.description;
          home = if account.home != "" then account.home else "/var/lib/${name}";
          createHome = false;
          shell = pkgs.nologin;
        }) config.ojuny.serviceAccounts;
      };
    };
}
