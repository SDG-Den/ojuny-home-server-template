/*
  @menu
  displayname = "Theme";
  icon = "preferences-desktop-theme-symbolic";
  order = 60;
  description = "Stylix palette for the panel and desktop";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-theme =
    { config, lib, pkgs, ... }:
    {
      imports = [
        inputs.stylix.nixosModules.stylix
        self.modules.nixos.system-theme-backend
      ];

      config = {
        # @option widget = "theme"; label = "Palette"; group = "Theme"; description = "Base16 palette used by Stylix and the nix-web-gui theme.";
        ojuny.style.palette = "nord";

        # @option widget = "dropdown"; label = "Polarity"; group = "Theme"; choices = [ "dark" "light" ];
        ojuny.style.polarity = "dark";

        stylix.enable = true;
        stylix.base16Scheme = "${pkgs.base16-schemes}/share/themes/${config.ojuny.style.palette}.yaml";
        stylix.polarity = config.ojuny.style.polarity;
      };
    };
}
