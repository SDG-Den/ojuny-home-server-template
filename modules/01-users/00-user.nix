/*
  @menu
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
      # @option widget = "users"; label = "Accounts";
      users.users = {
        administrator = {
          isNormalUser = true;
          uid = 1000;
          description = "administrator";
          extraGroups = [
            "networkmanager"
            "wheel"
            "video"
            "input"
            "fileshare"
            "media"
          ];
          hashedPassword = "$y$j9T$1zUfnY16H7sBtvpgIgufJ0$5B/rFVytqJ9UIdBovnz5/q21GbbcsqnGtGa/ubHh3R2";
          openssh.authorizedKeys.keys = [ ];

        };

        den = {
          description = "den";
          isNormalUser = true;
          extraGroups = [
            "networkmanager"
            "fileshare"
            "media"
          ];
          hashedPassword = "$6$MKcOdKqYEPOMZ2BS$sBVtxxGZu7/U86iEH7.I..Z4NJ61ZuWgCtjab0Xe8sa4XgRr7L/qMVBwQ9npueHZiaMGwgp1E9jSu27wlBOyu.";
        };

        angie = {
          description = "angie";
          isNormalUser = true;
          extraGroups = [
            "networkmanager"
            "fileshare"
            "media"
          ];
          hashedPassword = "$6$/ivYp7g9bnIVuwB5$MNZ5c2/.6i0IX1RiNcRnTF9EidvBL8kBu61rtXaeGMkrqycB3pqdNyGe3o2zKH//VWcz79hqrpAAoOfl4qm2j1";
        };

        olaf = {
          description = "olaf";
          isNormalUser = true;
          extraGroups = [ "networkmanager" ];
          hashedPassword = "$6$QakdwmkxqoOJVBD1$xm3U1USVVbrF1hlCUgucR/Hi3zgfP4KiBhJv0fJPyytzbqoy3Ufct/S1hJbZ5zLv30DQuQqX3QGd6YeEBux6n/";
        };
      };
      ojuny.primaryUser = "administrator";

    };

  };

}
