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
        # @option widget = "switch"; label = "Enable ownCloud"; group = "ownCloud"; description = "Run ownCloud Infinite Scale.";
        ojuny.owncloud.enable = false;

        # @option widget = "spin"; label = "Port"; group = "ownCloud"; min = 1; max = 65535; description = "Internal ownCloud web port.";
        ojuny.owncloud.port = 9200;

        # @option widget = "dropdown"; label = "Exposure"; group = "ownCloud"; choices = [ "proxy" "direct" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.owncloud.expose = "proxy";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname, for example cloud.example.com. When set, the reverse proxy serves it with TLS and ownCloud advertises it as its public URL.";
        ojuny.owncloud.publicHost = null;

        # @option widget = "text"; label = "Data directory"; group = "Storage"; description = "ownCloud data directory. Point this at a mounted disk or share to offload it.";
        ojuny.owncloud.stateDir = "/var/lib/ojuny/ocis";

        # @option widget = "text"; label = "Config directory"; group = "Storage"; advanced = true; nullable = true; description = "Directory containing ocis.yaml. Empty uses <stateDir>/config.";
        ojuny.owncloud.configDir = null;

        # @option widget = "text"; label = "Environment file"; group = "Secrets"; advanced = true; nullable = true; description = "Optional environment file for additional secrets.";
        ojuny.owncloud.environmentFile = null;

        # @option widget = "switch"; label = "Generate config"; group = "Configuration"; description = "Create ocis.yaml and the admin password when missing.";
        ojuny.owncloud.generateConfig = true;

        # @option widget = "switch"; label = "Generate secrets"; group = "Secrets"; description = "Generate OCIS_JWT_SECRET and COLLABORATION_WOPI_SECRET when the secrets file is missing.";
        ojuny.owncloud.generateSecrets = true;

        # @option widget = "text"; label = "Secrets file"; group = "Secrets"; advanced = true; description = "Secrets environment file. Empty uses <stateDir>/secrets/ocis.env.";
        ojuny.owncloud.secretsFile = "";
      };
    };
}
