{ ... }:

{
  flake.modules.nixos.system-proxy-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.proxy;
      services = lib.filterAttrs (
        _: service:
        service.enable && service.proxy.enable && (service.proxy.upstream != "" || service.port > 0)
      ) config.ojuny.services;

      upstream =
        service:
        if service.proxy.upstream != "" then
          service.proxy.upstream
        else
          "http://127.0.0.1:${toString service.port}";

      virtualHosts = lib.mapAttrs' (
        _: service:
        lib.nameValuePair "${service.hostName}.${cfg.domain}" {
          extraConfig = "reverse_proxy ${upstream service}";
        }
      ) services;
    in
    {
      services.caddy = lib.mkIf cfg.enable {
        enable = true;
        virtualHosts = virtualHosts;
      };

      networking.firewall = lib.mkIf (cfg.enable && cfg.openFirewall) {
        allowedTCPPorts = [
          80
          443
        ];
      };
    };
}
