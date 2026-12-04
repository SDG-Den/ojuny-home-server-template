{ ... }:

{
  flake.modules.nixos.system-theme-backend =
    { lib, ... }:
    {
      options.ojuny.style = {
        palette = lib.mkOption {
          type = lib.types.str;
          default = "nord";
          description = "Base16 scheme name from pkgs.base16-schemes.";
        };

        polarity = lib.mkOption {
          type = lib.types.enum [
            "dark"
            "light"
          ];
          default = "dark";
          description = "Theme polarity.";
        };
      };
    };
}
