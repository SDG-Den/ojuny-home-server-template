/*
  @menu
  displayname = "Mounts";
  icon = "drive-harddisk-symbolic";
  order = 10;
  description = "Data disks, filesystem tools and disk health";
  category = "04-Storage";
*/

{ self, ... }:

{
  flake.modules.nixos.system-mounts =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ self.modules.nixos.system-mounts-backend ];

      config = {
        # @option widget = "mounts"; label = "Data disks"; group = "Mounts"; description = "Internal data disks and partitions. The generated Nix uses UUIDs. Core filesystems stay in the generated hardware module.";
        fileSystems = {
          "/srv/share/media" = {
            device = "/var/lib/ojuny/media";
            fsType = "ext4";
            options = [
              "bind"
              "nofail"
            ];
          };
        };

        # @option widget = "switch"; label = "Periodic TRIM"; group = "Maintenance";
        ojuny.mounts.fstrim = true;

        # @option widget = "switch"; label = "btrfs scrub"; group = "Maintenance";
        ojuny.mounts.btrfsScrub = false;

        # @option widget = "switch"; label = "SMART health monitoring"; group = "Health";
        ojuny.mounts.smartd = false;

        services.fstrim.enable = config.ojuny.mounts.fstrim;
        services.btrfs.autoScrub.enable = config.ojuny.mounts.btrfsScrub;
        services.smartd.enable = config.ojuny.mounts.smartd;
        systemd.services.smartd.serviceConfig.SuccessExitStatus = [ 17 ];

        boot.supportedFilesystems = [
          "exfat"
          "f2fs"
          "ntfs"
        ];

        environment.systemPackages = with pkgs; [
          btrfs-progs
          cryptsetup
          dosfstools
          e2fsprogs
          exfatprogs
          f2fs-tools
          ntfs3g
          rsync
          smartmontools
          util-linux
          xfsprogs
        ];
      };
    };
}
