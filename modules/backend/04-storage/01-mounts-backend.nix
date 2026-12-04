{ ... }:

{
  flake.modules.nixos.system-mounts-backend =
    { lib, ... }:
    {
      options.ojuny.mounts = {
        fstrim = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run fstrim on a timer.";
        };

        btrfsScrub = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run a scheduled btrfs scrub.";
        };

        smartd = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Run smartd for disk health reporting.";
        };
      };
    };
}
