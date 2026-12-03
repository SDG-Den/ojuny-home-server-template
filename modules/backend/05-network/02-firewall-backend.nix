{ ... }:

{
  flake.modules.nixos.system-firewall-backend =
    { config, lib, ... }:
    let
      direct = lib.filterAttrs (
        _: service: service.enable && service.expose == "direct" && service.port > 0
      ) config.ojuny.services;

      tcp = lib.filterAttrs (
        _: service: service.protocol == "http" || service.protocol == "https" || service.protocol == "tcp"
      ) direct;

      udp = lib.filterAttrs (_: service: service.protocol == "udp") direct;

      ports = values: map (service: service.port) (lib.attrValues values);
    in
    {
      options.ojuny.firewall = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable the NixOS firewall.";
        };

        trustedInterfaces = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Interfaces that bypass the firewall.";
        };

        extraTCPPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Additional TCP ports to open.";
        };

        extraUDPPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Additional UDP ports to open.";
        };
      };

      config = {
        networking.firewall.allowedTCPPorts = ports tcp;
        networking.firewall.allowedUDPPorts = ports udp;
      };
    };
}
