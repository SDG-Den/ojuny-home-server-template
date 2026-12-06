# Home Server Roadmap

Status: living implementation plan.

## Goals

- A forkable home server template that installs through the ISO and `nix-connect`.
- One top-level domain, per-service subdomains, optional public FQDNs.
- Automatic media stack provisioning with qBittorrent and Seerr.
- Real monitoring with Prometheus and Grafana.
- Generated secrets are discoverable and changeable through `ojuny-server`.

## Decisions

- Download client: qBittorrent.
- Media requests: Seerr (`ghcr.io/seerr-team/seerr`), replacing Jellyseerr.
- Media passwords: generated when missing, surfaced, changeable.
- Management CLI: small `ojuny-server` surface for generated passwords.
- Monitoring: Prometheus + Grafana; Uptime Kuma removed; Glances kept.
- Alerting: Prometheus rules plus Grafana unified alerting; no Alertmanager in v1.
- Grafana and Prometheus: proxied, LAN-only by default.
- Public indexers: seeded where practical; credential-based indexers stay manual.
- Nyaa (`nyaa.si`): optional anime indexer.
- No Alertmanager unless routing/deduplication is needed later.

## 1. Build and template shape

- `flake.nixosConfigurations.<host>` must match the configured hostname.
- No `fixture` system in the home server template.
- `users-backend` is imported once through `host-imports`.
- Generated user pages must not drop backend imports.
- `smartd` tolerates exit 17 on VMs without SMART.
- Hydra jobsets:
  - the `name` column is editable (`firstValueEditable = true`)
  - incomplete rows are ignored with a warning
- Apply the same fixes to the installed flake.

Acceptance: `sudo ojuny rebuild` reaches activation with no host/Hydra/smartd assertion failure.

## 2. Network, domain and proxy

- `ojuny.domain` is the top-level domain on the Network page.
- Each service has a `hostName` option labeled Subdomain.
- Internal FQDN: `<subdomain>.<server-hostname>.<top-level-domain>`.
- DNS records come from `ojuny.services`.
- Internal Caddy vhosts are HTTP on port 80.
- Optional `publicHost` adds a public vhost.
- `ojuny.proxy.tls` enables HTTPS for public vhosts.
- `ojuny.proxy.acmeEmail` configures ACME.
- `proxy.localOnly` restricts a vhost to `ojuny.proxy.localCidrs`.
- DNS warns when generated from a DHCP address.
- Static IPv4 or an explicit `ojuny.dns.address` is required for stable records.

Acceptance: enabling the proxy creates `sub.host.domain` DNS and Caddy entries; public hosts get TLS; remote clients receive 403 for local-only services.

## 3. Service UX and secrets

- Every user-facing option has a description.
- Theme page uses the nix-web-gui `theme` widget.
- Generated secrets:
  - Pi-hole: `ojuny-server password get pihole`
  - Media: `ojuny-server password get media`
  - Grafana: `ojuny-server password get grafana`
- `ojuny-server password set <service>` writes a new value atomically and restarts the service.
- Pi-hole cannot reuse the NixOS password hash directly; use the generated password or supply a plaintext password file.

Acceptance: every generated secret is retrievable and replaceable without editing the flake.

## 4. Media stack

- qBittorrent service with generated password and registry entry.
- Generated media admin password and API keys.
- `ojuny.media.integrate` provisioning service:
  - waits for services
  - creates media root folders
  - adds qBittorrent as download client
  - connects Prowlarr to Radarr/Sonarr/Lidarr
  - adds public indexers
  - creates Jellyfin libraries
  - configures Seerr with Jellyfin, Radarr and Sonarr
  - is idempotent and retries
- `ojuny.media.indexers` default public list:
  - 1337x
  - The Pirate Bay
  - YTS
  - EZTV
  - TorrentGalaxy
  - LimeTorrents
  - Internet Archive
  - Academic Torrents
- Optional: Nyaa (`nyaa.si`) for anime.
- Credential-based indexers remain manual.
- Public indexers may be geo-blocked, Cloudflare-protected or unreliable.

Acceptance: with a working indexer, a Seerr request reaches Radarr/Sonarr, downloads through qBittorrent, imports into the media root, and appears in Jellyfin.

## 5. Monitoring

- Keep Glances.
- Remove Uptime Kuma.
- Add Prometheus:
  - node exporter
  - blackbox exporter for registry services
  - optional database exporters
- Add Grafana:
  - Prometheus datasource
  - provisioned dashboards
  - generated admin password
  - unified alerting contact points and rules
- Prometheus and Grafana are proxied and LAN-only by default.
- Alerting without Alertmanager:
  - Prometheus evaluates rules and shows pending/firing alerts
  - Grafana unified alerting sends notifications through contact points
- No Alertmanager in v1.
- Add Alertmanager only if routing, grouping, deduplication or Grafana-independent alerts are needed.

Acceptance: Grafana opens with the Prometheus datasource and dashboards; alerts are visible and can notify through a configured contact point.

## 6. Validation and rollout

- `nix flake check --impure path:/home/den/repos/ojuny-home-server-template`
- `nix run .#check`
- Apply to `/home/administrator/repos/nix-flake`
- `sudo ojuny rebuild`
- Update:
  - `docs/network.md`
  - `docs/services.md`
  - `docs/install.md`
  - `docs/media.md`
  - `docs/monitoring.md`
  - `README.md`
  - `DRAFT.md`
- Commit in logical groups:
  1. build/template shape
  2. domain/subdomain/proxy
  3. secrets and UX
  4. media provisioning
  5. monitoring
