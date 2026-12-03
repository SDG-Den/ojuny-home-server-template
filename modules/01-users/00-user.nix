/*
  @menu
  displayname = "Users";
  icon = "avatar-default-symbolic";
  order = 10;
  description = "Primary account and login access";
  category = "01-Users";
*/

{ ... }:

{
  flake.modules.nixos.users =
    { config, lib, pkgs, ... }:
    {
      options.ojuny.primaryUser = lib.mkOption {
        type = lib.types.str;
        default = "user";
        description = "Primary interactive account. This account owns the installed flake and signs in to the panel.";
      };

      config = {
        # @option widget = "users"; label = "Accounts"; description = "System accounts and SSH keys.";
        users.users = {
          user = {
            isNormalUser = true;
            uid = 1000;
            description = "Primary account";
            extraGroups = [ "wheel" ];
            hashedPassword = "!";
            openssh.authorizedKeys.keys = [ ];
            shell = pkgs.bash;
          };
        };

        ojuny.primaryUser = "user";
        users.mutableUsers = false;
      };
    };
}
