# Backup and restore

## Server backups

The Backup page controls:

- enable
- snapshot tag
- paths
- excludes
- database dumps
- dump directory

Targets are configured separately:

- name
- repository path or URL
- password file
- enable

The repository is a normal target row, so it can point at:

- a local disk: `/mnt/backup/restic`
- a mounted network share: `/mnt/nas/restic`
- a restic URL such as `sftp:` or `s3:`

The password file is generated when missing.

## Schedule and retention

The Schedule page sets the systemd calendar spec and randomized delay.

The Retention page sets:

- keep last
- keep daily
- keep weekly
- keep monthly
- keep yearly

Pruning runs after the backup.

## Database dumps

When database dumps are enabled, the backup prepare command writes:

```text
<dumpDir>/postgresql.sql
<dumpDir>/mysql.sql
```

The dump directory is included in the backup automatically.

## Client `/home` backups

The server can run a restic REST endpoint for client devices:

- enable the client backup server
- set its repository directory, which may be a mounted disk or share
- set the port and firewall

The client runs the Ojuny restic patch and sets its repository to:

```text
rest:http://<server>:<port>/
```

The client restic patch owns `/home`. The server backup page owns server data.

Keep append-only mode off while the client patch runs `restic forget --prune`.

## Secrets

OwnCloud and Pi-hole generate their own secrets on first use.

Rotate ownCloud generated secrets:

```console
ojuny-ocis-rotate-secrets
```

This replaces `OCIS_JWT_SECRET` and `COLLABORATION_WOPI_SECRET`, then restarts
ownCloud and the collaboration service. Existing sessions and WOPI tokens are
invalidated.

Rotate the Pi-hole web password:

```console
ojuny-pihole-rotate-password
```

This replaces `FTLCONF_webserver_api_password` and restarts the Pi-hole
container.

## Restore

Restore server data into a fresh install with the same flake:

1. Install the system.
2. Restore the flake repository and its lock.
3. Restore the restic repository password file.
4. Restore selected paths:
   ```console
   restic restore latest --target /
   ```
5. Restore database dumps:
   ```console
   sudo -u postgres psql -f /var/lib/ojuny/backup/dumps/postgresql.sql
   ```
6. Rebuild and reboot.

The Nix store is reproducible from the flake and does not need a backup.
