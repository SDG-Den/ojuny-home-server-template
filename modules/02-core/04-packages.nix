/*
  @menu
  displayname = "Packages";
  icon = "package-x-generic-symbolic";
  order = 40;
  description = "Extra system packages";
  category = "02-Core";
*/

{ ... }:

{
  flake.modules.nixos.system-packages =
    { config, lib, pkgs, ... }:
    {
      options.ojuny.packages.extra = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "Additional system packages.";
      };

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
