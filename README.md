# ojuny-home-server-template

Headless home NAS and server template for Ojuny.

This is a forkable NixOS flake. It provides the base server, a browser panel,
and a set of optional services that are off until enabled. Provisioning and
installation are handled by the Ojuny ISO or `nix-connect`; this repository
follows the regular Ojuny template module contract so either route can install
it.

## What it provides

- `nix-web-gui` as the settings and control panel.
- `ojuny-cli` and `ojuny-patches-cli` installed system-wide.
- Glance as the dashboard, with service links and health checks.
- A web manual for this template plus the upstream Ojuny manual.
- `nix-connect` for LAN device management, pairing and SSH access.
- DNS through dnsmasq, always enabled.
- Optional internal Pi-hole ad blocking.
- Authelia single sign-on derived from the Users page, on by default.
- Caddy reverse proxy with generated virtual hosts, on by default.
- Optional WireGuard VPN.
- Data mounts, NFS and SMB shares, PostgreSQL and MariaDB.
- Restic server backups and a restic REST endpoint for client `/home` backups.
- Optional Docker, Glances, Prometheus/Grafana monitoring, ownCloud and Collabora.
- Optional Hydra and LAN cache.
- Optional media stack: Prowlarr, Bazarr, Radarr, Sonarr, Lidarr, Jellyfin and
  Seerr.

## Layout

```text
flake.nix                 inputs and install-facing apps
modules/
  01-users/               primary account and service accounts
  02-core/                system, panel, dashboard, packages, nix-connect, theme
  03-services/            Docker, monitoring, Pi-hole, ownCloud, office
  04-storage/             mounts, shares, databases
  05-network/             network, firewall, DNS, proxy, VPN
  06-media/               media stack
  07-build/               Hydra and cache
  08-backup/              restic server and client targets
  09-server/              generated hardware, host, imports, extra daemons
  backend/                option declarations and derived service wiring
  patches/                patch engine, no pre-included patches
scripts/                  setup, hardware generation and template checks
docs/                     install, services, network, storage, backup, recovery
```

Each page file carries an `@menu` header and the user-facing `@option`
assignments. Its backend declares the options and owns the derived wiring.
Important settings remain visible on the page.

## Install routes

The template exposes the regular Ojuny preparation apps:

```console
nix run .#prepare-repo -- --root <path> ...
nix run .#regenerate-hardware -- --root <path> ...
nix run .#setup
nix run .#check
```

The ISO and `nix-connect` routes may call `prepare-repo`,
`regenerate-hardware` and the optional `ojuny-bootorder` helper. Provisioning,
`nixos-anywhere`, disk layout and first-boot install are not part of this
repository.

The module contract is:

- `flake.modules.nixos.system-configuration`
- `flake.modules.nixos.users`
- `flake.modules.nixos.host-imports`
- `flake.modules.nixos.system-hardware`
- `flake.modules.nixos.system-bootloader`
- `flake.modules.nixos.system-hardware-quirks`
- `flake.nixosConfigurations.<host>`

`ojuny.repoPath` is the single source of truth for the installed flake
location and is projected to `/etc/ojuny/flake-path`.

## Panel

The panel runs `nix-web-gui` with `withOjunyWidgets = true`, so Ojuny widgets
such as Docker are available. The panel uses PAM and the account created by the
install route.

Glance is separate from the panel. It groups enabled services into bookmarks
and uses a compact monitor widget for health.

The manual is served at `manual.<hostname>.<domain>` when the reverse proxy is
enabled. Its landing page links to this template's manual, built from `docs/`,
and the upstream Ojuny manual from the `ojuny-manual` input.

## Identity

Identity is on by default. Authelia derives its users from the normal accounts
on the Users page. Accounts with a usable password are available to the portal;
accounts with a locked password are skipped. Grafana OIDC turns on once at
least one account has a password. The account password hash is reused, so a user who
can sign in to the panel can sign in to the account portal with the same
password; there is no second identity password and no certificate to install.

The portal is served at `auth.<hostname>.<domain>` over the internal HTTP
proxy. It provides OIDC for services that support it (Grafana is wired by
default) and can gate services that do not. When `ojuny.identity.publicHost`
is set, the reverse proxy serves the portal with its normal public TLS
certificate; otherwise the portal stays LAN-only HTTP.

Users with a locked password (`!`) are skipped. Set a password on the Users
page before enabling identity. The generated Authelia secrets, including the
Grafana OIDC client credential, live in `/var/lib/ojuny/identity` and are
created once by a oneshot service.

## Scope

Implemented service pages are optional and off by default unless noted:

- DNS is always enabled and always owns port 53.
- The reverse proxy and identity are enabled by default. Identity skips
  accounts with a locked password.
- `nix-connect` is enabled by default.
- Pi-hole is internal DNS; dnsmasq forwards to it when enabled.
- No RAID/ZFS pool management.
- No AdGuard Home provider.
- No OnlyOffice provider.
- No Prometheus/Grafana stack.
- No public multi-tenant hosting or HA clustering.
- No automatic port forwarding.

## Documentation

- [Install and template contract](docs/install.md)
- [Services](docs/services.md)
- [Network](docs/network.md)
- [Storage](docs/storage.md)
- [Backup and restore](docs/backup.md)
- [Recovery](docs/recovery.md)
- [Development conventions](docs/development.md)
- [Service shape](docs/service-shape.md)
- [nix-web-gui handoff](docs/nix-web-gui-changes.md)
