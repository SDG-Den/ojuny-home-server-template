{ self, ... }:

{
  flake.modules.nixos.host-imports = {
    imports = [
      self.modules.nixos.system-configuration
      self.modules.nixos.system-networking
      self.modules.nixos.system-firewall
      self.modules.nixos.system-dns
      self.modules.nixos.system-proxy
      self.modules.nixos.system-hardware
      self.modules.nixos.system-bootloader
      self.modules.nixos.users
      self.modules.nixos.users-service-accounts
      self.modules.nixos.system-webui
      self.modules.nixos.system-dashboard
      self.modules.nixos.system-packages
      self.modules.nixos.system-nixconnect
      self.modules.nixos.system-theme
      self.modules.nixos.system-services-registry
    ];
  };
}
