# Network

## DNS

dnsmasq is always enabled and owns port 53. The DNS page controls:

- local domain, default `lan`
- upstream resolvers
- address used for generated service records

Enabled services with `dns.enable` get a record:

```text
<hostName>.<domain>
```

The default record address is the address configured on the Network page.

### Pi-hole

Pi-hole is optional and internal:

- DNS listens on `127.0.0.1:5335`.
- Web UI listens on `127.0.0.1:8081` when proxied, or `0.0.0.0:8081` when direct.
- dnsmasq forwards unknown queries to `127.0.0.1#5335` when Pi-hole is enabled.
- When Pi-hole is off, dnsmasq forwards to the DNS page upstreams.
- Pi-hole forwards to the same upstreams, so there is no loop.

Pi-hole never listens on port 53.

## Reverse proxy

Caddy is optional. When enabled, it generates a virtual host for every enabled
service with `expose = "proxy"`:

```text
<hostName>.<proxy-domain>
```

The proxy backend maps each vhost to its internal upstream. Services with
`expose = "direct"` are opened on the primary network interface instead.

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
| 80/443 | Caddy |
| 3000 | Hydra |
| 3001 | Uptime Kuma |
| 5000 | `nix-serve-ng` |
| 5055 | `nix-cache-discovery` |
| 5060/5061 | `nix-connect` |
| 5335 | Pi-hole DNS, localhost only |
| 61208 | Glances |
| 8081 | Pi-hole web UI |
| 8082 | Homepage |
| 8787 | `nix-web-gui` |
| 51820/UDP | WireGuard |
