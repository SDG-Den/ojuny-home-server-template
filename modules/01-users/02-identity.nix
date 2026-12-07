/*
  @menu
  displayname = "Identity";
  icon = "dialog-password-symbolic";
  order = 30;
  description = "Single sign-on using the same accounts as the panel";
  category = "01-Users";
*/

{ self, ... }:

{
  flake.modules.nixos.users-identity =
    { config, ... }:
    {
      config = {
        # @option widget = "switch"; label = "Enable single sign-on"; group = "Identity"; description = "Run Authelia and derive its users from the normal accounts on the Users page. It stays inactive until a normal account has a password.";
        ojuny.identity.enable = true;

        # @option widget = "text"; label = "Subdomain"; group = "Identity"; description = "Internal subdomain. The portal is served at <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.identity.hostName = "auth";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; nullable = true; description = "Optional public hostname for the account portal. Public TLS uses the reverse proxy certificate. Leave empty for LAN-only HTTP.";
        ojuny.identity.publicHost = null;

        # @option widget = "spin"; label = "Port"; group = "Identity"; min = 1; max = 65535; advanced = true; description = "Authelia loopback listener port.";
        ojuny.identity.port = 9091;

        # @option widget = "switch"; label = "Require two-factor"; group = "Security"; description = "Require TOTP or WebAuthn in addition to the account password.";
        ojuny.identity.twoFactor = false;

        # @option widget = "text"; label = "State directory"; group = "Identity"; advanced = true; description = "Directory for generated identity secrets and OIDC client configuration.";
        ojuny.identity.stateDir = "/var/lib/ojuny/identity";
      };
    };
}
