# Install and template contract

Provisioning and installation are handled by the Ojuny ISO or `nix-connect`.
This repository only provides the flake and the preparation apps those routes
expect.

## Template module contract

The installer and `nix-connect` find generated files by the flake module they
declare, not by path:

| Content | Module |
| --- | --- |
| System settings | `flake.modules.nixos.system-configuration` |
| User account | `flake.modules.nixos.users` |
| Host imports | `flake.modules.nixos.host-imports` |
| Hardware | `flake.modules.nixos.system-hardware` |
| Bootloader | `flake.modules.nixos.system-bootloader` |
| Hardware quirks | `flake.modules.nixos.system-hardware-quirks` |
| Host | `flake.nixosConfigurations.<host>` |
| Facter report | `modules/facter.json` fallback |

`ojuny.repoPath` is the installed flake location. The running system projects
the absolute path to `/etc/ojuny/flake-path`, sets `OJUNY_REPO_PATH` and
`OJUNY_FLAKE`, and installs `ojuny-cli` plus `ojuny-patches-cli` system-wide.

## Applications

The flake exposes:

```console
nix run .#prepare-repo -- --root <path> ...
nix run .#regenerate-hardware -- --root <path> ...
nix run .#seed-home -- --home <home> --flake-path <path> --username <name> --hostname <name> --shell <shell>
nix run .#setup
nix run .#check
```

### `prepare-repo`

Prepares a clone in place or copies the template into an empty root. It writes
the user, hostname, state version, time zone, locale and keymap into the
modules that declare them.

Custom installs omit `--template` and prepare `--root` in place. The bundled
installer may pass `--template`.

### `regenerate-hardware`

Writes the generated `system-hardware` and `system-bootloader` modules and the
facter report. It accepts `--root`, `--target-root`, `--firmware`,
`--boot-device` and `--extra-boot-config`.

### `seed-home`

Optional template-owned pre-seed app used by installers and `setup`. It
requires `--home`, `--flake-path`, `--username`, `--hostname` and `--shell`,
creates the parent directories and writes
`<home>/.config/nix-settings-gui/config.json` cleanly with only `flake_path`
and `rebuild_command = "sudo ojuny rebuild"`. It does not write desktop terminal
or reload fields and does not chown the directories.

### `setup`

Interactive convenience path for a fork. It clones the fork, generates the
hardware and user modules, wires the host, runs `seed-home`, and prints the
rebuild command. Provisioning a blank machine is not part of this app.

After the fork URL, `setup` lists the branches in that fork and prompts:

```console
Branch of your fork [repository default]:
```

Pick a listed branch or type any branch name. An empty answer keeps the
repository default branch. The branch can also be set without prompting:

```console
nix run .#setup -- --branch <name>
nix run .#setup -- -b <name>
OJUNY_BRANCH=<name> nix run .#setup
```

An unknown argument prints `setup: unknown argument` and exits 2. An invalid
branch name prints `setup: invalid branch: <name>` and exits 2.

### `check`

Runs the template validator:

```console
nix run .#check
```

It checks the required modules, the host, Nix evaluation, and rejects the
temporary Ojuny test SSH key.

### `ojuny-bootorder`

The regular contract allows a template to expose `ojuny-bootorder`. This
template does not require it; the ISO and `nix-connect` fall back to their
bundled helper when the app is absent.

## Generated files

Do not edit generated files by hand:

- the detected `system-hardware` module
- the detected `system-bootloader` module
- `facter.json`
- the detected `system-hardware-quirks` module
- the generated user account file

Regenerate hardware with `nix run .#regenerate-hardware`.

## Validation

Before installing:

```console
nix flake check
nix run .#check
```
