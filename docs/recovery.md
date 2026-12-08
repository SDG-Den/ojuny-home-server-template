# Recovery

## Panel and SSH

The panel runs independently from the optional service stack. If a service
fails, the panel can still start and be used to disable it.

SSH access is provided through `nix-connect`. Root login is disabled and
password authentication is off.

## NixOS generations

NixOS generations are complete bootable systems. To recover from a bad update:

1. Reboot.
2. Select the previous generation in the bootloader.
3. Run a rebuild after fixing the configuration.

Rollback restores system state, not user files or imperative service data.

## Service recovery

The dashboard lists enabled services with health checks. For a failed service:

1. Open the panel.
2. Disable the service.
3. Rebuild.
4. Inspect logs after the panel is stable.

Common commands:

```console
systemctl status <service>
journalctl -u <service>
```

## Nextcloud

The generated local admin password is stored in:

```text
/var/lib/ojuny/nextcloud/admin.env
```

Read it with:

```console
ojuny-server password get nextcloud
```

LDAP users sign in with their Users page account. The local `admin` account is
only for initial recovery and can be changed in the Nextcloud UI.

## Pi-hole

The generated web password is stored in:

```text
/var/lib/ojuny/pihole/pihole.env
```

Rotate it with:

```console
ojuny-pihole-rotate-password
```

If Pi-hole is broken, disable it and dnsmasq falls back to the DNS page
upstreams.

## Not provided

This template does not provide a custom factory-reset or disk-replacement flow.
Those belong to the ISO or `nix-connect` install and recovery routes.
