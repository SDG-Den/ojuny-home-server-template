/*
  @menu
  displayname = "Service accounts";
  icon = "system-users-symbolic";
  order = 20;
  description = "Non-login accounts used by services";
  category = "01-Users";
*/

{ self, ... }:

{
  flake.modules.nixos.users-service-accounts =
    { config, lib, pkgs, ... }:
    {
      imports = [ self.modules.nixos.users-service-accounts-backend ];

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
