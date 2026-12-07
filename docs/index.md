# Ojuny Home Server Manual

This is the manual for the `ojuny-home-server-template` flake. It covers the
install contract, the service pages, networking, storage, backup, recovery and
the development conventions used by this repository.

The Ojuny project manual is available separately and is bundled with this
template at `/ojuny/`.

## Start here

- [Install and template contract](install.md)
- [Services](services.md)
- [Network](network.md)
- [Backup and restore](backup.md)
- [Recovery](recovery.md)

## Scope

The template is a forkable NixOS flake for a single headless home server. The
panel, dashboard, DNS, reverse proxy and loopback LDAP are enabled by default.
Application services such as media, office and monitoring are enabled per
page.
