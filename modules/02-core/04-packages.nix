/*
  @menu
  displayname = "Packages";
  icon = "package-x-generic-symbolic";
  order = 40;
  description = "Extra system packages";
  category = "02-Core";
*/

{ self, ... }:

{
  flake.modules.nixos.system-packages =
    { config, pkgs, ... }:
    {
      imports = [ self.modules.nixos.system-packages-backend ];

      config = {
        # @option widget = "packages"; label = "Extra packages"; group = "Packages";
        ojuny.packages.extra = [ ];

        environment.systemPackages = with pkgs; [
          curl
          git
          htop
          jq
          tmux
        ] ++ config.ojuny.packages.extra;
      };
    };
}
