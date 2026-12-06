{ self, ... }:

{
  flake.modules.nixos.host-imports = {
    imports = [
      self.modules.nixos.system-configuration
      self.modules.nixos.system-networking
      self.modules.nixos.system-firewall
      self.modules.nixos.system-vpn
      self.modules.nixos.system-dns
      self.modules.nixos.system-proxy
      self.modules.nixos.system-hardware
      self.modules.nixos.system-bootloader
      self.modules.nixos.system-hardware-quirks
      self.modules.nixos.users
      self.modules.nixos.users-backend
      self.modules.nixos.users-service-accounts
      self.modules.nixos.system-webui
      self.modules.nixos.system-dashboard
      self.modules.nixos.system-packages
      self.modules.nixos.system-nixconnect
      self.modules.nixos.system-theme
      self.modules.nixos.system-services-registry
      self.modules.nixos.system-mounts
      self.modules.nixos.system-shares
      self.modules.nixos.system-databases
      self.modules.nixos.system-backup
      self.modules.nixos.system-backup-targets
      self.modules.nixos.system-backup-schedule
      self.modules.nixos.system-backup-retention
      self.modules.nixos.system-docker
      self.modules.nixos.system-monitoring
      self.modules.nixos.system-pihole
      self.modules.nixos.system-owncloud
      self.modules.nixos.system-office
      self.modules.nixos.system-hydra
      self.modules.nixos.system-cache
      self.modules.nixos.media-downloads
      self.modules.nixos.media-stack
      self.modules.nixos.media-movies
      self.modules.nixos.media-shows
      self.modules.nixos.media-music
      self.modules.nixos.media-jellyfin
      self.modules.nixos.system-extra-daemons
      self.modules.nixos.system-ojuny-server
    ];
  };
}
