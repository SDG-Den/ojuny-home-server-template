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
- `nix-connect` for LAN device management, pairing and SSH access, with optional
  server mode for private-VPN management of your own devices.
- DNS through dnsmasq, always enabled.
- Optional internal Pi-hole ad blocking.
- Loopback LDAP bridge for service authentication from the Users page.
- Caddy reverse proxy with generated virtual hosts, on by default.
- Optional WireGuard VPN.
- Data mounts, NFS and SMB shares, PostgreSQL and MariaDB.
- Restic server backups and a restic REST endpoint for client `/home` backups.
- Optional Docker, Glances, Prometheus/Grafana monitoring, Nextcloud and Collabora.
- Optional Hydra and LAN cache.
- Optional media stack: Prowlarr, Bazarr, Radarr, Sonarr, Lidarr, Jellyfin and
  Seerr.

## Layout

```text
flake.nix                 inputs and install-facing apps
modules/
  01-users/               primary account and service accounts
  02-core/                system, panel, dashboard, packages, nix-connect, theme
  03-services/            Docker, monitoring, Pi-hole, Nextcloud, office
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
nix run .#seed-home -- --home <home> --flake-path <path> --username <name> --hostname <name> --shell <shell>
nix run .#setup
nix run .#check
```

The template-owned `seed-home` app writes only the server fields (`flake_path`
and `rebuild_command`) to `<home>/.config/nix-settings-gui/config.json`. It
creates parent directories without changing ownership and writes no desktop
terminal, reload or DMS fields. `setup` runs it after user and host generation.

`nix run .#setup` is the interactive fork path. After the fork URL it lists the
fork's branches and prompts `Branch of your fork [repository default]: `.
Choose a listed branch, type another branch name, or leave it empty for the
repository default. Set the branch up front with `--branch <name>`, its short
form `-b <name>`, or `OJUNY_BRANCH=<name>`:

```console
nix run .#setup -- --branch <name>
OJUNY_BRANCH=<name> nix run .#setup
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

The bare `<hostname>.<domain>` redirects to the dashboard. The internal LDAP
page is hidden and always on; its advanced settings appear under **Show hidden**
in the panel.

## LDAP

The panel uses PAM against `users.users`. For services, the template runs a
loopback OpenLDAP directory generated from the same normal accounts:

```text
ldap://127.0.0.1:3893
dc=ojuny,dc=lan
```

Each account becomes an LDAP entry with:

```text
userPassword: {CRYPT}<users.users.<name>.hashedPassword>
```

OpenLDAP is built with `--enable-crypt`, so it validates the same yescrypt or
SHA-512 hash as PAM through libxcrypt. There is no second password, no
enrollment step, no separate user database and no certificate. Accounts with a
locked password are skipped.

Grafana is wired to this directory by default: the same panel username and
password produce the Grafana account, with `wheel` mapped to Admin and other
users to Viewer. Other LDAP-capable services can use the same directory.
Services without LDAP support remain local-account exceptions behind the
reverse proxy.

Web SSO protocols require HTTPS and reject plain HTTP redirects and session
cookies, so they are not part of the LAN-only HTTP setup. LDAP is used instead
because it works over loopback and accepts the existing Linux password hashes.

## Nextcloud

Nextcloud is the optional cloud storage service. Enable it on the Nextcloud
page. It uses the loopback LDAP directory, so Users page accounts sign in with
their existing password. The generated local fallback account is `admin`:

```console
ojuny-server password get nextcloud
```

CalDAV and CardDAV are served by Nextcloud at:

```text
http://cloud.<hostname>.<domain>/remote.php/dav/
```

Enable the Office page to add Collabora document editing.

## Scope

Implemented service pages are optional and off by default unless noted:

- DNS is always enabled and always owns port 53.
- The reverse proxy and loopback LDAP bridge are enabled by default. LDAP
  skips accounts with a locked password.
- `nix-connect` is enabled by default. Its server mode is optional and off by default; its VPN port defaults to 51821 so it does not collide with the WireGuard page default 51820.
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
