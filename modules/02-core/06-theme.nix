/*
  @menu
  displayname = "Theme";
  icon = "preferences-desktop-theme-symbolic";
  order = 60;
  description = "Stylix palette for the panel and dashboard";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-theme =
    { config, lib, pkgs, ... }:
    let
      stylixColor =
        name:
        let
          value = config.lib.stylix.colors.${name};
        in
        if lib.hasPrefix "#" value then value else "#" + value;
    in
    {
      imports = [
        inputs.stylix.nixosModules.stylix
        self.modules.nixos.system-theme-backend
      ];

      config = {
        # @option widget = "dropdown"; label = "Palette"; group = "Theme"; choices = [ "nord" "everforest-dark-hard" "catppuccin-mocha" "gruvbox-dark-hard" "solarized-dark" ];
        ojuny.style.palette = "nord";

        # @option widget = "dropdown"; label = "Polarity"; group = "Theme"; choices = [ "dark" "light" ];
        ojuny.style.polarity = "dark";

        stylix.enable = true;
        stylix.base16Scheme = "${pkgs.base16-schemes}/share/themes/${config.ojuny.style.palette}.yaml";
        stylix.polarity = config.ojuny.style.polarity;

        services.nix-web-gui.theme = config.ojuny.style.palette;

        services.homepage-dashboard.customCSS = ''
          :root {
            --color-bg: ${stylixColor "base00"};
            --color-bg-alt: ${stylixColor "base01"};
            --color-fg: ${stylixColor "base05"};
            --color-accent: ${stylixColor "base0D"};
          }
          body {
            background-color: var(--color-bg);
            color: var(--color-fg);
          }
          .service-card, .bookmark {
            background-color: var(--color-bg-alt);
          }
          a {
            color: var(--color-accent);
          }
        '';
      };
    };
}
