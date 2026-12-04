/* @menu
   displayname = "Users";
   icon = "avatar-default-symbolic";
   order = 10;
   description = "User Accounts";
   category = "01-Users";
*/

{ self, inputs, ... }: {

  flake.modules.nixos.users = { pkgs, ... }: {

    imports = [ ];

    config = {
      /* @option widget = "users"; label = "Accounts"; */
      users.users = {
        administrator = {
          isNormalUser = true;
          uid = 1000;
          description = "administrator";
          extraGroups = [ "networkmanager" "wheel" "video" "input" ];
          hashedPassword = "$y$j9T$1zUfnY16H7sBtvpgIgufJ0$5B/rFVytqJ9UIdBovnz5/q21GbbcsqnGtGa/ubHh3R2";
          openssh.authorizedKeys.keys = [ ];

        };
      };
      ojuny.primaryUser = "administrator";

    };

  };

}
