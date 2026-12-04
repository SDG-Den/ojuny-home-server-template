# Service shape

This is the contract for adding a new service page and backend.

A service has:

- one page file under a numbered module directory
- one backend file under the matching `modules/backend/` directory
- a registry entry in `ojuny.services`
- optional data paths, secrets and backup paths

The network, DNS, Caddy, firewall, Homepage and backup layers derive from the
registry. Do not wire the same port or hostname in several places.

## Page file

The page keeps the menu, the user-facing assignments and the backend import:

```nix
/*
  @menu
  displayname = "Example";
  icon = "applications-system-symbolic";
  order = 60;
  description = "Example service";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-example =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-example-backend ];

      config = {
        # @option widget = "switch"; label = "Enable example"; group = "Example";
        ojuny.example.enable = false;

        # @option widget = "spin"; label = "Port"; group = "Example"; min = 1; max = 65535;
        ojuny.example.port = 4321;

        # @option widget = "dropdown"; label = "Exposure"; group = "Example"; choices = [ "proxy" "direct" ];
        ojuny.example.expose = "proxy";
      };
    };
}
```

Important settings stay on the page. Do not put user-facing settings only in
the backend.

## Backend file

The backend declares the options and owns the wiring:

```nix
{ ... }:

{
  flake.modules.nixos.system-example-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.example;
    in
    {
      options.ojuny.example = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run the example service.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 4321;
          description = "Example service port.";
        };

        expose = lib.mkOption {
          type = lib.types.enum [ "direct" "proxy" ];
          default = "proxy";
          description = "Expose the service directly or through Caddy.";
        };

        dataDir = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/ojuny/example";
          description = "Example state directory.";
        };
      };

      config = {
        services.example = lib.mkIf cfg.enable {
          enable = true;
          dataDir = cfg.dataDir;
          openFirewall = false;
        };

        ojuny.services.example = lib.mkIf cfg.enable {
          enable = true;
          displayName = "Example";
          description = "Example service";
          port = cfg.port;
          protocol = "http";
          hostName = "example";
          expose = cfg.expose;
          dashboard.category = "Services";
        };

        ojuny.backup.paths = lib.mkAfter (lib.optional cfg.enable cfg.dataDir);
      };
    };
}
```

## Registry fields

Use only the fields you need:

```nix
ojuny.services.example = {
  enable = true;
  displayName = "Example";
  description = "Example service";
  port = 4321;
  protocol = "http";
  hostName = "example";
  expose = "proxy";
  proxy = {
    enable = true;
    upstream = "http://127.0.0.1:4321";
    websockets = false;
  };
  dns.enable = true;
  health.enable = true;
  health.path = "/";
  dashboard.enable = true;
  dashboard.category = "Services";
  dashboard.icon = "";
  backup.enable = true;
};
```

`expose` behavior:

- `proxy`: Caddy generates a vhost; firewall does not open the service port.
- `direct`: firewall opens the port on the primary interface.
- `vpn-only`: intended for VPN-only access.
- `local`: no firewalling.

## Storage and backup

- Put state under a configurable directory, defaulting under `/var/lib/ojuny/`.
- Add the state directory to `ojuny.backup.paths`.
- Do not add large media libraries or caches to server backups.
- Use `systemd.tmpfiles.rules` to create directories with the service group.

Example:

```nix
systemd.tmpfiles.rules = lib.mkIf cfg.enable [
  "d ${cfg.dataDir} 0700 example example -"
];

ojuny.backup.paths = lib.mkAfter (lib.optional cfg.enable cfg.dataDir);
```

## Shared databases

PostgreSQL and MariaDB are always-running shared instances. A service adds its
database to the matching list; it must not start a second database server.

```nix
ojuny.databases.postgresql.databases = lib.mkAfter (lib.optional cfg.enable "example");
```

Use the same pattern for MariaDB:

```nix
ojuny.databases.mysql.databases = lib.mkAfter (lib.optional cfg.enable "example");
```

The database name should match the service account name so Unix socket peer
authentication works. The backup backend checks the actual
`services.postgresql.enable` / `services.mysql.enable` state, so the dumps
cover every database in the shared instances.

## Secrets

Do not put secrets in the flake. Use one of:

- an environment file option, generated on first use
- a systemd `EnvironmentFile`
- a dedicated `*-secrets` oneshot service

If the service needs generated secrets, add a rotation command as well.

## Service accounts

Prefer the service's native `user` and `group` options. If the service needs a
shared media or storage group, create it in the shared backend and add the
service user to it.

Use the Service accounts page only for accounts that are not created by the
service module.

## Widgets

Use existing widgets:

- `switch`, `dropdown`, `text`, `spin`, `list`
- `table-list`, `table-attrset`, `submodule`
- `mounts`, `users`, `docker`

If a new widget is genuinely required, add it to both
`nix-settings-gui` and `nix-web-gui` as a generalized widget. Do not add an
Ojuny Home Server-specific widget.

## Validation

For a new service:

1. Add the page and backend.
2. Add the page to `modules/09-server/00-imports.nix`.
3. Check the option path with the settings GUI scanner rules.
4. Run:
   ```console
   nix flake check --impure path:.
   ```
5. Evaluate a configuration with the service enabled.
6. Confirm Caddy, DNS, firewall, Homepage and backup entries are generated.

## Reference pages

- Docker: `modules/03-services/05-docker.nix`
- Monitoring: `modules/03-services/04-monitoring.nix`
- ownCloud: `modules/03-services/01-owncloud.nix`
- Media stack: `modules/06-media/01-stack.nix`
- Extra daemons: `modules/09-server/01-extra-daemons.nix`
