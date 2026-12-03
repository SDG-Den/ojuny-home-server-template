/*
  @menu
  displayname = "Shares";
  icon = "folder-network-symbolic";
  order = 20;
  description = "NFS and SMB exports";
  category = "04-Storage";
*/

{ self, ... }:

{
  flake.modules.nixos.system-shares =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-shares-backend ];

      config = {
        # @option widget = "switch"; label = "Enable NFS"; group = "NFS";
        ojuny.shares.nfs.enable = false;

        # @option widget = "switch"; label = "Open firewall"; group = "NFS";
        ojuny.shares.nfs.openFirewall = true;

        # @option widget = "table-list"; label = "NFS exports"; columns = [ "path" "clients" "options" ]; columnTypes = [ "str" "str" "str" ]; addLabel = "Add export"; group = "NFS"; description = "Clients and options are space-separated.";
        ojuny.shares.nfs.exports = [ ];

        # @option widget = "switch"; label = "Enable SMB"; group = "SMB"; description = "SMB users still need a Samba password set with smbpasswd -a.";
        ojuny.shares.smb.enable = false;

        # @option widget = "switch"; label = "Open firewall"; group = "SMB";
        ojuny.shares.smb.openFirewall = true;

        # @option widget = "table-list"; label = "SMB shares"; columns = [ "name" "path" "users" "readOnly" ]; columnTypes = [ "str" "str" "str" "bool" ]; addLabel = "Add share"; group = "SMB"; description = "Users are space-separated. Set a Samba password with smbpasswd -a <user> once.";
        ojuny.shares.smb.shares = [ ];
      };
    };
}
