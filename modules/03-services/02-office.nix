/*
  @menu
  displayname = "Office";
  icon = "x-office-document-symbolic";
  order = 20;
  description = "Collabora Online with ownCloud WebOffice. OwnCloud generates its secrets automatically; run ojuny-ocis-rotate-secrets to rotate them.";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-office =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-office-backend ];

      config = {
        # @option widget = "switch"; label = "Enable office"; group = "Office";
        ojuny.office.enable = false;

        # @option widget = "spin"; label = "Collabora port"; group = "Office"; min = 1; max = 65535; advanced = true;
        ojuny.office.collaboraPort = 9980;

        # @option widget = "text"; label = "Collabora subdomain"; group = "Office"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.office.collaboraHostName = "collabora";

        # @option widget = "spin"; label = "WOPI port"; group = "Office"; min = 1; max = 65535; advanced = true;
        ojuny.office.wopiPort = 9300;

        # @option widget = "text"; label = "WOPI subdomain"; group = "Office"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.office.wopiHostName = "wopi";
      };
    };
}
