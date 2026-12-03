/*
  @menu
  displayname = "Users";
  icon = "avatar-default-symbolic";
  order = 10;
  description = "Primary account and login access";
  category = "01-Users";
*/

{ self, ... }:

{
  flake.modules.nixos.users =
    { config, pkgs, ... }:
    {
      imports = [ self.modules.nixos.users-backend ];

      config = {
        # @option widget = "users"; label = "Accounts"; description = "System accounts and SSH keys.";
        users.users = {
          user = {
            isNormalUser = true;
            uid = 1000;
            description = "Primary account";
            extraGroups = [ "wheel" ];
            hashedPassword = "!";
            openssh.authorizedKeys.keys = [ "# replace with your SSH public key" ];
            shell = pkgs.bash;
          };
        };

        ojuny.primaryUser = "user";
        users.mutableUsers = false;
      };
    };
}
