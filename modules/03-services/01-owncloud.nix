/*
  @menu
  displayname = "ownCloud";
  icon = "folder-cloud-symbolic";
  order = 10;
  description = "ownCloud Infinite Scale. ocis.yaml, the admin password and service secrets are generated when missing.";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-owncloud =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-owncloud-backend ];

      config = {
        # @option widget = "switch"; label = "Enable ownCloud"; group = "ownCloud";
        ojuny.owncloud.enable = false;

        # @option widget = "spin"; label = "Port"; group = "ownCloud"; min = 1; max = 65535;
        ojuny.owncloud.port = 9200;

        # @option widget = "dropdown"; label = "Exposure"; group = "ownCloud"; choices = [ "proxy" "direct" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.owncloud.expose = "proxy";

        # @option widget = "text"; label = "Data directory"; group = "Storage";
        ojuny.owncloud.stateDir = "/var/lib/ojuny/ocis";

        # @option widget = "text"; label = "Config directory"; group = "Storage"; advanced = true; nullable = true;
        ojuny.owncloud.configDir = null;

        # @option widget = "text"; label = "Environment file"; group = "Secrets"; advanced = true; nullable = true;
        ojuny.owncloud.environmentFile = null;

        # @option widget = "switch"; label = "Generate config"; group = "Configuration"; description = "Create ocis.yaml and the admin password when missing.";
        ojuny.owncloud.generateConfig = true;

        # @option widget = "switch"; label = "Generate secrets"; group = "Secrets";
        ojuny.owncloud.generateSecrets = true;

        # @option widget = "text"; label = "Secrets file"; group = "Secrets"; advanced = true; description = "Empty uses <stateDir>/secrets/ocis.env.";
        ojuny.owncloud.secretsFile = "";
      };
    };
}
