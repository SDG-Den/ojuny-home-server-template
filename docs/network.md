# Network

## DNS

dnsmasq is always enabled and owns port 53. The Network page sets the top-level
domain, default `lan`. The DNS page controls:

- upstream resolvers
- address used for generated service records

Enabled services with `dns.enable` get a record:

```text
<subdomain>.<server-hostname>.<top-level-domain>
```

The record address is `ojuny.dns.address` when set, otherwise the IPv4 address
on the Network page.

Use a static IPv4 address for the server, or set `ojuny.dns.address`
explicitly. A DHCP address can change, which makes the generated records stale.

### Pi-hole

Pi-hole is optional and internal:

- DNS listens on `127.0.0.1:5335`.
- Web UI listens on `127.0.0.1:8081` when proxied, or `0.0.0.0:8081` when direct.
- dnsmasq forwards unknown queries to `127.0.0.1#5335` when Pi-hole is enabled.
- When Pi-hole is off, dnsmasq forwards to the DNS page upstreams.
- Pi-hole forwards to the same upstreams, so there is no loop.

Pi-hole never listens on port 53.

## Reverse proxy

Caddy is enabled by default. It generates an internal virtual host for every
enabled service with `expose = "proxy"`:

```text
<subdomain>.<server-hostname>.<top-level-domain>
```

Internal vhosts are served over HTTP on port 80. A service with `publicHost`
also gets a public vhost. When `ojuny.proxy.tls` is true, public vhosts are
served over HTTPS with Caddy automatic TLS. Set `ojuny.proxy.acmeEmail` for
ACME registration.

A service with `proxy.localOnly = true` has its internal HTTP vhost restricted
to `ojuny.proxy.localCidrs` (default loopback, RFC1918 and private IPv6 ranges).
Non-LAN clients receive `403`. This is the default for internal vhosts,
including Prometheus and Grafana. A `publicHost` vhost is still served
separately.

The proxy backend maps each vhost to its internal upstream. Services with
`expose = "direct"` are opened on the primary network interface instead.

## Web panel and dashboard

The web panel is registered as `webui` and the dashboard as `dashboard`. Their
internal names are:

```text
webui.<server-hostname>.<top-level-domain>
dashboard.<server-hostname>.<top-level-domain>
```

Each page has a subdomain field and an optional public FQDN.

## VPN

WireGuard is optional:

- interface, default `wg0`
- server address, default `10.44.0.1/24`
- UDP port, default `51820`
- private key file, default `/var/lib/ojuny/wireguard/private.key`
- peer table with public key, allowed IPs, endpoint and keepalive

The VPN device is not created by Nix. Place the private key file outside the
flake with restrictive permissions.

Remote access requires a forwarded UDP port on the router unless an overlay
network is used.

### nix-connect server VPN

The Nix-connect page has an optional server mode. It uses its own WireGuard
interface, default `nixconnect0`, and its own UDP port, default `51821`, kept
separate from the WireGuard page default `51820`. The overlay defaults to
`10.250.0.0/24`. The reduced server web UI is served behind Caddy at
`nixconnect.<server-hostname>.<top-level-domain>` with local PAM login on
loopback port `8789`.

Remote access requires forwarding the configured nix-connect server UDP port
unless the server is reachable directly.

## Firewall

The firewall page controls:

- firewall enable
- trusted interfaces
- extra TCP ports
- extra UDP ports

Service ports are derived from `ojuny.services`:

- `direct` services open their port on the primary interface
- `proxy` services use Caddy on 80/443
- `local` services are not opened
- DNS always opens 53
- `nix-connect` opens its information/control ports and the SSH port

## Default ports

| Port | Service |
| --- | --- |
| 22 | SSH through `nix-connect` |
| 53 | dnsmasq |
| 80/443 | Caddy; bare `<hostname>.<domain>` redirects to the dashboard |
| 3000 | Hydra |
| 3002 | Grafana |
| 3893 | OpenLDAP, loopback only |
| 5000 | `nix-serve-ng` |
| 5055 | `nix-cache-discovery` |
| 5056 | Seerr |
| 5060/5061 | `nix-connect` |
| 5335 | Pi-hole DNS, localhost only |
| 61208 | Glances |
| 8080 | qBittorrent |
| 8081 | Pi-hole web UI |
| 8082 | Glance |
| 8083 | Manual |
| 8085 | Nextcloud |
| 8096 | Jellyfin |
| 8787 | `nix-web-gui` |
| 9090 | Prometheus |
| 9100 | node exporter |
| 9115 | blackbox exporter |
| 9980 | Collabora Online |
| 51820/UDP | WireGuard |
| 51821/UDP | nix-connect server VPN |
| 8789 | nix-connect server web UI (proxied through Caddy) |
