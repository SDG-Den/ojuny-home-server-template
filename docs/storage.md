# Storage

## Mounts

The Mounts page reuses the `mounts` widget. It manages `fileSystems` entries
for data disks and network locations. Core filesystems stay in the generated
hardware module.

The page also controls:

- periodic `fstrim`
- btrfs scrub
- SMART monitoring

There is no RAID or ZFS pool management. Data disks are mounted directly.

## Shares

### NFS

The NFS section controls:

- enable
- firewall
- export table with path, clients and options

Clients and options are space-separated. Port 2049 is opened when NFS and its
firewall switch are enabled.

### SMB

The SMB section controls:

- enable
- firewall
- share table with name, path, users and read-only

Users are space-separated and become the Samba `valid users` list. Root is
always invalid.

NixOS does not create Samba passwords declaratively. Set one once per user:

```console
sudo smbpasswd -a <user>
```

Share paths are created by `systemd.tmpfiles`.

## Databases

PostgreSQL and MariaDB are the always-running shared database instances for the
server. The Databases page manages their database lists; it does not start or
stop the engines.

### PostgreSQL

Each database also creates a same-name PostgreSQL user with database ownership.
Native services use Unix socket peer authentication, so the service account name
should match the database name.

### MariaDB

Each database creates a same-name MariaDB user with full privileges on that
database.

Database ports are not opened by the firewall. Native services use the local
socket.

Hydra uses the shared PostgreSQL instance. Service backends that need a shared
database should append their database name with `lib.mkAfter`.

## Backup scope

The server backup includes `/var/lib/ojuny` by default. Media library paths are
excluded. Database dumps are written to the configured dump directory and
included automatically.
