/*
  @menu
  displayname = "Shares";
  icon = "folder-network-symbolic";
  order = 20;
  description = "NFS exports";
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
        ojuny.shares.nfs.openFirewall = true;

        # @option widget = "text"; label = "Clients"; group = "NFS"; advanced = true; description = "Networks allowed to mount the shares. Empty allows any client.";
        ojuny.shares.nfs.clients = "";

        # @option widget = "table-list"; label = "Shares"; columns = [ "path" "group" "readOnly" ]; columnTypes = [ "str" "str" "bool" ]; firstValueEditable = true; addLabel = "Add share"; group = "NFS"; description = "A share is a folder plus the group that may access it. The group is created automatically; add it to users on the Users page to grant access.";
        ojuny.shares.nfs.shares = [ ];
      };
    };
}
