# nix-web-gui changes for Ojuny Home Server

Status: design handoff. This document describes changes for the `nix-web-gui`
repository. It is not implemented in the Home Server template.

## Purpose

The Home Server template uses `nix-web-gui` as its panel and currently needs the
existing `docker` widget. The widget already exists and works, but it is grouped
with the Ojuny desktop widgets and is hidden in the minimal build.

This handoff generalizes the Docker widget so it is available to any
`nix-web-gui` consumer. It does not add a new Ojuny-specific component.

## Current behavior

The Docker widget is a generic container editor:

- One row per container.
- Fields: `image`, `ports`, `volumes`, `environment`, `autoStart`.
- Empty fields are hidden.
- Add, remove and rename work.
- The widget owns the container attribute set and writes it literally.

Current gating:

- `frontend/packages/ui/src/lib/features.ts` includes `"docker"` in
  `OJUNY_WIDGET_KINDS`.
- `frontend/packages/app/src/pages/Shell.svelte` derives `ojunyPaths` from
  `OJUNY_WIDGET_KINDS`, so the field is filtered out when `OJUNY_WIDGETS` is
  false.
- `frontend/packages/ui/src/lib/components/Control.svelte` shows the minimal
  build notice for Ojuny widget kinds when `OJUNY_WIDGETS` is false.
- `modules/nixos.nix` describes `withOjunyWidgets` as including the Docker
  widget.
- `docs/widgets.md` documents Docker in the Ojuny-specific widget group.

The Home Server template currently sets `withOjunyWidgets = true` to use the
Docker editor. That works because this is an Ojuny product, but it also pulls in
the unrelated desktop widgets.

## Change 1: Move Docker into the base widget set

### Required edits

1. `frontend/packages/ui/src/lib/features.ts`

   Remove `"docker"` from `OJUNY_WIDGET_KINDS`. The result should be:

   ```ts
   export const OJUNY_WIDGET_KINDS = new Set([
     "menu",
     "plugins",
     "bar",
     "dock",
     "grid-configuration",
   ]);
   ```

2. `frontend/packages/app/src/pages/Shell.svelte`

   No logic change is expected. `addableWidgets` and `compositeWidgets` should
   keep `"docker"`. `ojunyPaths` is derived from `OJUNY_WIDGET_KINDS`, so
   removing Docker from the set is sufficient.

3. `frontend/packages/ui/src/lib/components/Control.svelte`

   No renderer change is expected. The `docker` branch must continue to render
   `CardCollection.svelte`-style row cards in both builds.

4. `modules/nixos.nix`

   Update the `withOjunyWidgets` description from:

   > Build with the Ojuny-specific bar, dock, menu, plugins, grid, and docker
   > widgets.

   to:

   > Build with the Ojuny-specific bar, dock, menu, plugins and grid widgets.

5. `docs/widgets.md`

   - Remove `docker` from the Ojuny-specific list in the minimal-build section.
   - Keep `docker` in the widget table.
   - Document that the Docker editor is available in both builds.
   - Keep `docker` in the `rawWidgets` list only if that is still the rendering
     path; otherwise update the description to the correct renderer.

6. `tests/widget-names.txt`

   Keep `docker`. Add or update the minimal-build parity fixture so Docker is
   expected in both builds.

### Behavior after the change

- Ojuny full build: unchanged.
- Minimal build: Docker editor appears normally; bar, dock, menu, plugins and
  grid-configuration remain hidden behind the minimal notice.
- Non-Ojuny consumers can use the Docker widget without enabling desktop
  widgets.

## Consumer contract

A page declares the Docker editor like this:

```nix
# @option widget = "docker"; label = "Containers"; group = "Containers";
ojuny.docker.containers = { };
```

The option shape is:

```nix
containers = {
  <name> = {
    image = "image:tag";
    ports = [ "127.0.0.1:8080:80" ];
    volumes = [ "/host/path:/container/path" ];
    environment = {
      KEY = "VALUE";
    };
    autoStart = true;
  };
};
```

The consumer backend maps the attribute set to its runtime, for example
`virtualisation.oci-containers.containers` on NixOS.

Generalization requirements:

- No Docker-specific option names in the engine.
- No Ojuny paths or desktop assumptions in the widget renderer.
- The widget must work for any flake-parts or NixOS module that declares the
  same attribute shape.
- The page must not rely on dynamic attribute names.

## Change 2: Future widgets

No new widget is required for the current Home Server shape. The following
rules apply if one becomes necessary:

1. Use an existing generic widget first:
   `table-list`, `table-attrset`, `submodule`, `list`, `switch`, `dropdown`,
   `text`, `spin`, `multiline`, `raw`, `mounts`, `users`.
2. If a new widget is genuinely needed, define a generalized option shape and
   implement it in both `nix-settings-gui` and `nix-web-gui`.
3. Keep the engine descriptor generic. Do not encode Ojuny Home Server service
   names or desktop concepts in the widget.
4. Add parity coverage in `tests/check-parity.sh`, `docs/widgets.md` and the
   widget-name list.
5. Add a minimal-build fixture proving the widget renders without the Ojuny
   desktop widget set.

## Acceptance criteria

- `nix build .#packages.x86_64-linux.nix-web-gui-minimal` builds.
- `nix build .#packages.x86_64-linux.default` builds.
- `checks.parity` passes.
- The minimal UI smoke fixture renders the Docker editor, not the Ojuny
  unavailable notice.
- The full Ojuny build still renders bar, dock, menu, plugins and
  grid-configuration as before.
- The Home Server template can use `widget = "docker"` with either
  `withOjunyWidgets = true` or, after this change, `withOjunyWidgets = false`.

## Out of scope

- New Docker container fields beyond `image`, `ports`, `volumes`,
  `environment` and `autoStart`.
- Docker Compose parsing.
- Service registry UI.
- Backup/restic widgets.
- Changes to GTK `nix-settings-gui`; Docker already exists there.

## Handoff summary

The only required `nix-web-gui` change is to remove `"docker"` from
`OJUNY_WIDGET_KINDS`, update the `withOjunyWidgets` description and
`docs/widgets.md`, and add the minimal-build coverage. The Home Server template
already has the Docker page and backend; it can keep
`withOjunyWidgets = true` until this lands, then switch to `false` if desired.
