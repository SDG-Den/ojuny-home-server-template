/*
  @menu
  displayname = "System";
  icon = "computer-symbolic";
  order = 10;
  description = "Host identity, locale, time and repository path";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-configuration =
    { config, ... }:
    {
      imports = [
        self.modules.nixos.system-configuration-backend
        self.modules.nixos.patches
        inputs.vgit.nixosModules.default
      ];

      config = {
        # @option widget = "switch"; label = "vgit"; group = "Git manager"; groupOrder = 55; order = 10; description = "Install vgit, the visual Git manager.";
        services.vgit.enable = true;
        # @option widget = "text"; label = "Hostname"; group = "Identity";
        networking.hostName = "homeserver";

        # @option widget = "dropdown"; label = "Time zone"; group = "Time and locale"; choices = [ "UTC" "Europe/Amsterdam" "Europe/London" "Europe/Berlin" "America/New_York" "America/Los_Angeles" "Asia/Tokyo" "Australia/Sydney" ];
        time.timeZone = "Europe/Amsterdam";

        # @option widget = "text"; label = "Default locale"; group = "Time and locale";
        i18n.defaultLocale = "en_US.UTF-8";

        # @option widget = "dropdown"; label = "Console keymap"; group = "Keyboard"; choices = [ "us" "uk" "de" "fr" "es" "nl" "dvorak" ];
        console.keyMap = "us";

        # @option widget = "text"; label = "Repository path"; group = "Paths"; advanced = true; description = "Absolute path, or a path relative to the primary user's home.";
        ojuny.repoPath = "repos/nix-flake";

        ojuny.flakeUpstream = "https://github.com/ojuny-project/ojuny-home-server-template";

        # @option widget = "switch"; label = "Enable patches"; group = "Patches"; description = "Import patch- modules placed in the repository.";
        ojuny.patches = false;

        system.stateVersion = "26.11";
        system.nixos.distroName = "Ojuny";
        system.nixos.distroId = "ojuny";

        nix.settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
        nix.settings.substituters = [
          "https://cache.nixos.org/"
          "https://nix-cache.duxlabs.dev"
        ];
        nix.settings.trusted-substituters = [
          "https://cache.nixos.org/"
          "https://nix-cache.duxlabs.dev"
        ];
        nix.settings.trusted-public-keys = [
          "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
          "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0="
        ];

        services.qemuGuest.enable = true;
      };
    };
}
