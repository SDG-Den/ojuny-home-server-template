/*
  @menu
  displayname = "Extra daemons";
  icon = "applications-system-symbolic";
  order = 10;
  description = "Additional systemd services. Use a dedicated page/backend for anything reusable.";
  category = "09-Server";
*/

{ self, ... }:

{
  flake.modules.nixos.system-extra-daemons =
    { ... }:
    {
      imports = [ self.modules.nixos.system-extra-daemons-backend ];

      config = {
        # @option widget = "table-attrset"; label = "Extra daemons"; columns = [ "enable" "description" "command" "user" "group" ]; columnTypes = [ "bool" "str" "str" "str" "str" ]; keyEditable = true; group = "Services"; description = "Systemd services keyed by unit name.";
        ojuny.extraDaemons = { };
      };
    };
}
