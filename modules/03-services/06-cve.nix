/*
  @menu
  displayname = "CVE scanner";
  icon = "security-high-symbolic";
  order = 60;
  description = "Scan public flakes for known vulnerabilities";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-cve =
    { ... }:
    {
      imports = [ self.modules.nixos.system-cve-backend ];

      config = {
        # @option widget = "switch"; label = "Enable CVE scanner"; group = "Scanner"; description = "Run the vulnerability scanner and its web panel.";
        ojuny.cve.enable = false;

        # @option widget = "text"; label = "Subdomain"; group = "Panel"; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.cve.hostName = "cve";

        # @option widget = "text"; label = "Public FQDN"; group = "Public access"; advanced = true; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; nullable = true; description = "Optional public hostname. The proxy still restricts access to ojuny.proxy.localCidrs.";
        ojuny.cve.publicHost = null;

        # @option widget = "spin"; label = "Port"; group = "Panel"; min = 1; max = 65535; advanced = true; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; description = "Loopback port used by the panel.";
        ojuny.cve.port = 8789;

        # @option widget = "list"; label = "Allowed groups"; itemLabel = "Group"; addLabel = "Add group"; group = "Access"; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; description = "System groups allowed to sign in and add flakes.";
        ojuny.cve.allowedGroups = [ "wheel" ];

        # @option widget = "switch"; label = "Anonymous view"; group = "Access"; advanced = true; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; description = "Allow unauthenticated read-only access. Administrators can also toggle this in the panel.";
        ojuny.cve.anonymousView = false;

        # @option widget = "spin"; label = "Scan interval"; group = "Scanning"; min = 60; max = 604800; advanced = true; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; description = "Seconds between scans of each registered flake.";
        ojuny.cve.scanInterval = 21600;

        # @option widget = "spin"; label = "Scans kept"; group = "Scanning"; min = 1; max = 500; advanced = true; visibleWhen.path = "ojuny.cve.enable"; visibleWhen.equals = true; description = "Number of scans retained per flake.";
        ojuny.cve.retentionScans = 20;
      };
    };
}
