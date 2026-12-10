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

        # A home server has no desktop UI. Stylix auto-enables a target for
        # every module it detects, which drags full Qt/GTK/GNOME/Chromium
        # closures (and qt6ct) onto the machine. Keep only console, fonts
        # and boot visuals.
        stylix.enableReleaseChecks = false;

        stylix.targets = lib.genAttrs
          [
            "chromium"
            "gnome"
            "gnome-text-editor"
            "gtk"
            "gtksourceview"
            "lightdm"
            "regreet"
            "qt"
            "spicetify"
            "nixvim"
            "nvf"
          ]
          (_: {
            enable = false;
          });
      };
    };
}
