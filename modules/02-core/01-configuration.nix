/*
  @menu
  displayname = "System";
  icon = "computer-symbolic";
  order = 10;
  description = "Host identity, locale, time and repository path";
  category = "02-Core";
*/

{ ... }:

{
  flake.modules.nixos.system-configuration =
    { config, lib, ... }:
    {
      options.ojuny.repoPath = lib.mkOption {
        type = lib.types.str;
        default = "repos/nix-flake";
        description = "Path to the installed flake, relative to the primary user's home or absolute.";
      };

      options.ojuny.patches = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Automatically import patch- modules placed in the repository.";
      };

      config = {
        # @option widget = "text"; label = "Hostname"; group = "Identity";
        networking.hostName = "ojuny";

        # @option widget = "dropdown"; label = "Time zone"; group = "Time and locale"; choices = [ "UTC" "Europe/Amsterdam" "Europe/London" "Europe/Berlin" "America/New_York" "America/Los_Angeles" "Asia/Tokyo" "Australia/Sydney" ];
        time.timeZone = "UTC";

        # @option widget = "text"; label = "Default locale"; group = "Time and locale";
        i18n.defaultLocale = "en_US.UTF-8";

        # @option widget = "dropdown"; label = "Console keymap"; group = "Keyboard"; choices = [ "us" "uk" "de" "fr" "es" "nl" "dvorak" ];
        console.keyMap = "us";

        # @option widget = "text"; label = "Repository path"; group = "Paths"; advanced = true; description = "Absolute path, or a path relative to the primary user's home.";
        ojuny.repoPath = "repos/nix-flake";

        # @option widget = "switch"; label = "Enable patches"; group = "Patches"; description = "Import patch- modules placed in the repository.";
        ojuny.patches = false;

        system.stateVersion = "26.11";
        system.nixos.distroName = "Ojuny";
        system.nixos.distroId = "ojuny";

        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];

        environment.etc."ojuny/flake-path".text = config.ojuny.repoPath;
      };
    };
}
