# Services

Optional application services are off by default. The panel, dashboard, DNS,
reverse proxy, identity and `nix-connect` are the core exceptions. Identity
stays inactive until a normal account has a usable password.

## Core

| Service | Default | Port | Notes |
| --- | --- | --- | --- |
| `nix-web-gui` | on | 8787 | Settings and control panel, PAM login |
| Glance | on | 8082 | Dashboard, service links and health checks |
| Manual | on | 8083 | Template manual and upstream Ojuny manual |
| dnsmasq DNS | on | 53 | Always enabled; owns the LAN DNS role |
| PostgreSQL | on | local socket | Shared database instance |
| MariaDB | on | local socket | Shared database instance |
| `nix-connect` | on | 5060/5061 | Device management, pairing and SSH access |
| OpenLDAP | on | 3893 | Loopback directory generated from the Users page; `{CRYPT}` hashes shared with PAM |
| Authelia | optional | 9091 | Public HTTPS SSO only; refuses plain HTTP |

## Network

| Service | Default | Port | Notes |
| --- | --- | --- | --- |
| Caddy reverse proxy | on | 80/443 | Generated virtual hosts from enabled services |
| WireGuard | off | 51820/UDP | Needs a forwarded UDP port for remote access |
| Pi-hole | off | 5335 internal, 8081 web | dnsmasq forwards to Pi-hole when enabled |

Pi-hole is not exposed on port 53. It is an internal service.

Authelia is internal HTTP behind Caddy. It reuses the Linux password hash
from `users.users`, so panel accounts work without a separate password or
enrollment step. Accounts with a locked password are skipped. A public FQDN
adds public TLS through the reverse proxy.

## Applications

| Service | Default | Port | Notes |
| --- | --- | --- | --- |
| Docker | off | 2375/2376 local | Docker widget and OCI containers |
| Glances | off | 61208 | Lightweight host overview |
| Prometheus | off | 9090 | Metrics and alert rules |
| Grafana | off | 3002 | Dashboards and alerting |
| ownCloud Infinite Scale | off | 9200 | Native `services.ocis`; generated config and secrets |
| Collabora Online | off | 9980 internal | Office integration with ownCloud |

Office also creates an internal WOPI endpoint on port 9300.

## Build

| Service | Default | Port | Notes |
| --- | --- | --- | --- |
| Hydra | off | 3000 | Declarative jobsets, default `ojuny-template` |
| `nix-cache-discovery` | off | 5055 | LAN cache and peer discovery |
| `nix-serve-ng` | automatic | 5000 | Enabled when Hydra is on and cache discovery is off |

Cache precedence:

1. `nix-cache-discovery` when enabled.
2. `nix-serve-ng` when Hydra is enabled and cache discovery is off.
3. No cache when both are off.

## Media

| Service | Default | Port | Notes |
| --- | --- | --- | --- |
| qBittorrent | off | 8080 | Download client |
| Prowlarr | off | 9696 | Indexer manager |
| Bazarr | off | 6767 | Subtitle manager |
| Radarr | off | 7878 | Movies |
| Sonarr | off | 8989 | TV shows |
| Lidarr | off | 8686 | Music |
| Jellyfin | off | 8096 | Media server |
| Seerr | off | 5056 | Request manager container |

Media services share:

- media root, default `/var/lib/ojuny/media`
- downloads root, default `/var/lib/ojuny/media/downloads`
- config root, default `/var/lib/ojuny/media-config`
- a `media` group

When `ojuny.media.integrate` is on, the provisioning service creates root
folders, adds qBittorrent as the download client, connects Prowlarr to
Radarr/Sonarr/Lidarr, seeds the configured public indexers, and configures
Jellyfin and Seerr where their APIs allow. Credential-based indexers stay
manual.

The media library is excluded from server backups; the config root is included.

## Backup

| Service | Default | Port | Notes |
| --- | --- | --- | --- |
| Server restic backups | off | | Paths, excludes and database dumps |
| Client restic REST server | off | 8000 | Repository for the client restic patch |

## Exposure

Each service is registered in `ojuny.services` with an exposure mode:

- `proxy`: Caddy generates a vhost and DNS generates a service name.
- `direct`: the service port is opened on the primary interface.
- `vpn-only`: reserved for services reachable through the VPN.
- `local`: internal only.

The default is `proxy` where a web UI exists and the reverse proxy is enabled.

## Out of scope

- AdGuard Home
- OnlyOffice
- Prometheus/Grafana
- RAID/ZFS pool management
- High availability or clustering
- Public multi-tenant hosting
- Automatic port forwarding
