{ ... }:

{
  flake.modules.nixos.system-nixconnect-backend =
    { config, lib, ... }:
    {
      config = lib.mkIf config.ojuny.nixconnect.enable {
        services.openssh = {
          enable = true;
          ports = [ config.ojuny.nixconnect.sshPort ];
          settings = {
            PermitRootLogin = "no";
            PasswordAuthentication = false;
          };
        };

        networking.firewall.allowedTCPPorts = [ config.ojuny.nixconnect.sshPort ];
      };
    };
}
