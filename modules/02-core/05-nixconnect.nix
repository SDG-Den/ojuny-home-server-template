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

        # @option widget = "switch"; label = "Remote sessions"; group = "Nix-connect"; advanced = true; description = "Allow other systems to remote into or cast to this device. Outbound remote-in and cast are always available.";
        ojuny.nixconnect.remote.enable = false;

        # @option widget = "switch"; label = "Remote clipboard"; group = "Nix-connect"; advanced = true; visibleWhen.path = "ojuny.nixconnect.remote.enable"; visibleWhen.equals = true; description = "Sync UTF-8 text between this device and the other end of a remote-in session.";
        ojuny.nixconnect.remote.clipboard = true;

        # @option widget = "switch"; label = "Auto-accept casts"; group = "Nix-connect"; advanced = true; visibleWhen.path = "ojuny.nixconnect.remote.enable"; visibleWhen.equals = true; description = "Start incoming Moonlight casts without a local approval prompt.";
        ojuny.nixconnect.remote.autoAcceptCast = false;

        # @option widget = "spin"; label = "Remote idle timeout"; group = "Nix-connect"; advanced = true; min = 10; max = 3600; unit = "s"; visibleWhen.path = "ojuny.nixconnect.remote.enable"; visibleWhen.equals = true; description = "Seconds without a connected client before a Sunshine session stops.";
        ojuny.nixconnect.remote.idleTimeout = 120;

        # @option widget = "dropdown"; label = "Remote capture"; group = "Nix-connect"; advanced = true; choices = [ "kms" "auto" "wlr" "portal" ]; visibleWhen.path = "ojuny.nixconnect.remote.enable"; visibleWhen.equals = true; description = "Sunshine capture backend. KMS captures any active display or TTY.";
        ojuny.nixconnect.remote.capture = "kms";

        # @option widget = "text"; label = "Remote display output"; group = "Nix-connect"; advanced = true; visibleWhen.path = "ojuny.nixconnect.remote.enable"; visibleWhen.equals = true; description = "Optional Sunshine output name. Empty selects the only connected output automatically and opens wlr-chooser when multiple outputs are connected.";
        ojuny.nixconnect.remote.output = "";

        services.nix-connect = {
          enable = config.ojuny.nixconnect.enable;
          gui.enable = false;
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
          remote = {
            enable = config.ojuny.nixconnect.remote.enable;
            clipboard = config.ojuny.nixconnect.remote.clipboard;
            autoAcceptCast = config.ojuny.nixconnect.remote.autoAcceptCast;
            idleTimeout = config.ojuny.nixconnect.remote.idleTimeout;
            capture = config.ojuny.nixconnect.remote.capture;
            output = config.ojuny.nixconnect.remote.output;
          };
        };
      };
    };
}
