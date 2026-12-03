{ ... }:

{
  flake.modules.nixos.system-packages-backend =
    { lib, ... }:
    {
      options.ojuny.packages.extra = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "Additional system packages.";
      };
    };
}
