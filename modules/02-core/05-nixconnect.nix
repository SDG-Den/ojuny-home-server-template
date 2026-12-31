/*
  @menu
  displayname = "Nix-connect";
  icon = "network-wired-symbolic";
  order = 50;
  description = "LAN device management, pairing and SSH access";
  category = "02-Core";
*/

{ self, inputs, ... }:

{
  flake.modules.nixos.system-nixconnect =
    { config, ... }:
    {
      imports = [
        inputs.nix-connect.nixosModules.server
        self.modules.nixos.system-nixconnect-backend
      ];

      config = {
        # @option widget = "switch"; label = "Enable nix-connect"; group = "Nix-connect";
        ojuny.nixconnect.enable = true;

        # @option widget = "spin"; label = "Information port"; group = "Nix-connect"; min = 1; max = 65535;
        ojuny.nixconnect.infoPort = 5060;

        # @option widget = "spin"; label = "Control port"; group = "Nix-connect"; min = 1; max = 65535;
        ojuny.nixconnect.controlPort = 5061;

        # @option widget = "spin"; label = "SSH port"; group = "Nix-connect"; min = 1; max = 65535;
        ojuny.nixconnect.sshPort = 22;

        # @option widget = "switch"; label = "Open firewall"; group = "Nix-connect";
        ojuny.nixconnect.openFirewall = true;

        # @option widget = "switch"; label = "Automatic discovery"; group = "Discovery";
        ojuny.nixconnect.discovery.auto = true;

        # @option widget = "list"; label = "Discovery ranges"; itemLabel = "CIDR"; addLabel = "Add range"; group = "Discovery"; visibleWhen.path = "ojuny.nixconnect.discovery.auto"; visibleWhen.equals = false;
        ojuny.nixconnect.discovery.ranges = [ ];

        # @option widget = "spin"; label = "Discovery interval"; group = "Discovery"; min = 1; max = 3600; unit = "s";
        ojuny.nixconnect.discovery.interval = 60;

        # @option widget = "switch"; label = "Enable server mode"; group = "Server"; description = "Host the nix-connect private management VPN and server directory. Devices on the server LAN that accept the selected management key join automatically.";
        ojuny.nixconnect.server.enable = false;

        # @option widget = "spin"; label = "Server VPN port"; group = "Server"; min = 1; max = 65535; description = "WireGuard UDP port for the nix-connect server VPN. Defaults to 51821 so it does not collide with the WireGuard page default 51820.";
        ojuny.nixconnect.server.vpnPort = 51821;

        # @option widget = "text"; label = "Public endpoint"; group = "Server"; description = "Public hostname or IP clients connect to. Empty uses the WireGuard page external endpoint, then the server address.";
        ojuny.nixconnect.server.publicHost = "";

        # @option widget = "text"; label = "Overlay CIDR"; group = "Server"; advanced = true; description = "Private IPv4 subnet for the nix-connect server VPN. Must not overlap the LAN or the WireGuard page network.";
        ojuny.nixconnect.server.cidr = "10.250.0.0/24";

        # @option widget = "spin"; label = "Directory port"; group = "Server"; advanced = true; min = 1; max = 65535; description = "VPN-only signed server directory port.";
        ojuny.nixconnect.server.directoryPort = 5062;

        # @option widget = "text"; label = "Interface"; group = "Server"; advanced = true; description = "WireGuard interface name used by the nix-connect server VPN.";
        ojuny.nixconnect.server.interface = "nixconnect0";

        # @option widget = "switch"; label = "Server web UI"; group = "Server web"; description = "Serve the reduced nix-connect server web UI behind the reverse proxy with local PAM login.";
        ojuny.nixconnect.server.web.enable = true;

        # @option widget = "spin"; label = "Web UI port"; group = "Server web"; min = 1; max = 65535; description = "Loopback HTTP port for the nix-connect server web UI.";
        ojuny.nixconnect.server.web.port = 8790;

        # @option widget = "text"; label = "Web UI subdomain"; group = "Server web"; description = "Subdomain label for the internal nix-connect server web UI FQDN.";
        ojuny.nixconnect.server.web.hostName = "nixconnect";

        services.nix-connect = {
          enable = config.ojuny.nixconnect.enable;
          initialAccount = config.ojuny.primaryUser;
          infoPort = config.ojuny.nixconnect.infoPort;
          controlPort = config.ojuny.nixconnect.controlPort;
          sshPort = config.ojuny.nixconnect.sshPort;
          openFirewall = config.ojuny.nixconnect.openFirewall;
          discovery = {
            auto = config.ojuny.nixconnect.discovery.auto;
            ranges = config.ojuny.nixconnect.discovery.ranges;
            interval = config.ojuny.nixconnect.discovery.interval;
          };
        };
      };
    };
}
