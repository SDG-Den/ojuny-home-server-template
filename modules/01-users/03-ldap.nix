/*
  @menu
  displayname = "LDAP";
  icon = "network-server-symbolic";
  order = 40;
  description = "Loopback LDAP bridge using the same Linux password hashes";
  category = "01-Users";
*/

{ self, ... }:

{
  flake.modules.nixos.users-ldap =
    { config, ... }:
    {
      imports = [ self.modules.nixos.users-ldap-backend ];

      config = {
        # @option widget = "switch"; label = "Enable LDAP"; group = "LDAP"; description = "Run a loopback OpenLDAP directory generated from the Users page. LDAP binds reuse the Linux password hash.";
        ojuny.ldap.enable = true;

        # @option widget = "spin"; label = "Port"; group = "LDAP"; min = 1; max = 65535; advanced = true; description = "Loopback LDAP listener port.";
        ojuny.ldap.port = 3893;

        # @option widget = "text"; label = "Base DN"; group = "LDAP"; advanced = true; description = "LDAP base DN and database suffix.";
        ojuny.ldap.baseDn = "dc=ojuny,dc=lan";

        # @option widget = "text"; label = "State directory"; group = "LDAP"; advanced = true; description = "Directory for the generated LDAP bind credential and client configuration.";
        ojuny.ldap.stateDir = "/var/lib/ojuny/ldap";
      };
    };
}
