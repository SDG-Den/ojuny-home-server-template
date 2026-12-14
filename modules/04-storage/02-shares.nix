/*
  @menu
  displayname = "Shares";
  icon = "folder-network-symbolic";
  order = 20;
  description = "NFS exports and SFTP access";
  category = "04-Storage";
*/

{ self, ... }:

{
  flake.modules.nixos.system-shares =
    { ... }:
    {
      imports = [ self.modules.nixos.system-shares-backend ];

      config = {
        # @option widget = "switch"; label = "Enable NFS"; group = "NFS";
        ojuny.shares.nfs.enable = false;

        # @option widget = "switch"; label = "Open firewall"; group = "NFS";
        ojuny.shares.nfs.openFirewall = false;

        # @option widget = "text"; label = "Clients"; group = "NFS"; advanced = true; description = "Networks allowed to mount the shares. Empty allows any client.";
        ojuny.shares.nfs.clients = "";

        # @option widget = "table-list"; label = "NFS shares"; columns = [ "path" "group" "readOnly" ]; columnTypes = [ "str" "str" "bool" ]; firstValueEditable = true; addLabel = "Add share"; group = "NFS"; description = "A share is a folder plus the group that may access it. The group is created automatically; add it to users on the Users page to grant access.";
        ojuny.shares.nfs.shares = [ ];

        # @option widget = "switch"; label = "Enable SFTP"; group = "SFTP"; description = "Members of a share group may log in over SFTP with their normal account.";
        ojuny.shares.sftp.enable = true;

        # @option widget = "text"; label = "Chroot directory"; group = "SFTP"; advanced = true; description = "All SFTP shares must live below this directory. It must be owned by root.";
        ojuny.shares.sftp.root = "/srv/share";

        # @option widget = "table-list"; label = "SFTP shares"; columns = [ "path" "group" "readOnly" ]; columnTypes = [ "str" "str" "bool" ]; firstValueEditable = true; addLabel = "Add share"; group = "SFTP"; description = "A share is a folder plus the group that may access it. Members log in over SFTP and are confined to the chroot directory.";
        ojuny.shares.sftp.shares = [
          {
            "path" = "/srv/share/files";
            "group" = "fileshare";
            "readOnly" = false;
          }
          {
            "path" = "/srv/share/media";
            "group" = "media";
            "readOnly" = false;
          }
        ];
      };
    };
}
