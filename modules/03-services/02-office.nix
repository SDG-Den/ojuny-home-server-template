/*
  @menu
  displayname = "Office";
  icon = "x-office-document-symbolic";
  order = 20;
  description = "Collabora Online for Nextcloud document editing";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-office =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-office-backend ];

      config = {
        # @option widget = "switch"; label = "Enable office"; group = "Office"; description = "Run Collabora Online for Nextcloud documents.";
        ojuny.office.enable = false;

        # @option widget = "spin"; label = "Collabora port"; group = "Office"; min = 1; max = 65535; advanced = true; description = "Internal Collabora port.";
        ojuny.office.collaboraPort = 9980;

        # @option widget = "text"; label = "Collabora subdomain"; group = "Office"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.office.collaboraHostName = "collabora";
      };
    };
}
