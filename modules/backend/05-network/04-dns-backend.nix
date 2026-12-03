{ ... }:

{
  flake.modules.nixos.system-dns-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.dns;
      services = lib.filterAttrs (_: service: service.enable && service.dns.enable) config.ojuny.services;
      address = if cfg.address != "" then cfg.address else config.ojuny.network.address;
    in
    {
      services.dnsmasq = lib.mkIf cfg.enable {
        enable = true;
        settings = {
          domain-needed = true;
          bogus-priv = true;
          server = cfg.upstreams;
          address = lib.mapAttrsToList (
            _: service: "/${service.hostName}.${cfg.domain}/${address}"
          ) services;
        };
      };

      networking.firewall = lib.mkIf (cfg.enable && cfg.openFirewall) {
        allowedTCPPorts = [ 53 ];
        allowedUDPPorts = [ 53 ];
      };
    };
}
