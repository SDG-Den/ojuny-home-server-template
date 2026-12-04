# Development conventions

## Page and backend split

A settings page is one `.nix` file with an `@menu` header. The page keeps:

- the menu metadata
- the user-facing `@option` assignments
- user-facing configuration

The matching backend module declares `options.ojuny.*` and owns derived wiring,
services, generated records and gated logic.

Important settings must remain visible on the page. Do not hide user-facing
options only in a backend.

## Option placement

Annotated options must be direct attribute bindings in a plain attribute set:

```nix
# @option widget = "switch"; label = "Enable example";
ojuny.example.enable = false;
```

Never place `@option` inside `lib.mkMerge`, a list literal, `map`, `forEach` or
`lib.optionalAttrs`.

## Service registry

Every service should register itself in `ojuny.services`:

```nix
ojuny.services.example = {
  enable = true;
  displayName = "Example";
  description = "Example service";
  port = 1234;
  protocol = "http";
  hostName = "example";
  expose = "proxy";
  dashboard.category = "Services";
};
```

The firewall, DNS, Caddy and Homepage backends derive from this registry.

## Widgets

Use existing generic widgets first:

- `switch`, `dropdown`, `text`, `spin`, `list`
- `table-list`, `table-attrset`, `submodule`
- `mounts`, `users`, `docker`

If a new widget is genuinely required, add it to `nix-settings-gui` and
`nix-web-gui` as a generalized widget, not an Ojuny Home Server-specific one.
See `docs/nix-web-gui-changes.md` and `docs/service-shape.md`.

## Generated files

Do not edit generated hardware, bootloader, facter or hardware-quirks files by
hand.

Regenerate hardware with:

```console
nix run .#regenerate-hardware
```

## Patches

The patch engine lives in:

```text
modules/patches/00-patches.nix
modules/patches/_gate.nix
```

There are no pre-included patches. Installed `patch-*` modules are imported
when `ojuny.patches` is true.

## Validation

Run:

```console
nix flake check
nix run .#check
```

The template check rejects the temporary Ojuny SSH test key.
