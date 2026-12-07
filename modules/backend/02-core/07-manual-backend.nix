{ inputs, ... }:

{
  flake.modules.nixos.system-manual-backend =
    { config, lib, pkgs, ... }:
    let
      cfg = config.ojuny.manual;

      templateSource = lib.cleanSourceWith {
        src = ../../..;
        filter =
          path: _type:
          let
            name = builtins.baseNameOf (toString path);
            pathString = toString path;
          in
          name != "result" && name != ".git" && !(lib.hasInfix "/manual/book" pathString);
      };

      templateBook = pkgs.stdenvNoCC.mkDerivation {
        pname = "ojuny-home-server-manual";
        version = "0.1.0";
        src = templateSource;
        nativeBuildInputs = [ pkgs.mdbook ];
        buildPhase = "mdbook build docs";
        installPhase = ''
          mkdir -p $out/share/ojuny-home-server-manual
          cp -r manual/book $out/share/ojuny-home-server-manual/book
        '';
      };

      ojunyBook = inputs.ojuny-manual.packages.${pkgs.stdenv.hostPlatform.system}.book;

      manualSite = pkgs.runCommand "ojuny-manual-site" { } ''
        mkdir -p $out/template $out/ojuny
        cp -r ${templateBook}/share/ojuny-home-server-manual/book/. $out/template/
        cp -r ${ojunyBook}/share/ojuny-manual/book/. $out/ojuny/
        cat > $out/index.html <<'EOF'
        <!doctype html>
        <html lang="en">
          <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>Ojuny Manuals</title>
            <style>
              :root { color-scheme: light dark; font-family: system-ui, sans-serif; }
              body { max-width: 52rem; margin: 4rem auto; padding: 0 1.5rem; line-height: 1.6; }
              a { color: inherit; }
              li { margin: .75rem 0; }
            </style>
          </head>
          <body>
            <h1>Ojuny Manuals</h1>
            <p>Choose a manual:</p>
            <ul>
              <li><a href="./template/">Home server manual</a> &mdash; this flake, services, network, storage, backup and recovery.</li>
              <li><a href="./ojuny/">Ojuny manual</a> &mdash; the upstream Ojuny installation, desktop, settings, CLI and components guide.</li>
            </ul>
          </body>
        </html>
        EOF
      '';

      bindAddress = if config.ojuny.proxy.enable then "127.0.0.1" else "0.0.0.0";
    in
    {
      options.ojuny.manual = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Serve the template manual and the upstream Ojuny manual as a web page.";
        };

        port = lib.mkOption {
          type = lib.types.port;
          default = 8083;
          description = "Manual web server port.";
        };

        hostName = lib.mkOption {
          type = lib.types.str;
          default = "manual";
          description = "Subdomain label. The internal FQDN is <hostName>.<server-hostname>.<top-level-domain>.";
        };

        publicHost = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Optional public FQDN for the manual. The reverse proxy serves it with the public TLS certificate.";
        };
      };

      config = lib.mkIf cfg.enable {
        systemd.services.ojuny-manual-web = {
          description = "Ojuny manuals web server";
          wantedBy = [ "multi-user.target" ];
          after = [ "network.target" ];
          serviceConfig = {
            ExecStart = "${pkgs.python3}/bin/python3 -m http.server ${toString cfg.port} --bind ${bindAddress} --directory ${manualSite}";
            DynamicUser = true;
            Restart = "on-failure";
            NoNewPrivileges = true;
            ProtectHome = true;
            ProtectSystem = "strict";
            PrivateTmp = true;
          };
        };

        ojuny.services.manual = {
          enable = true;
          displayName = "Manual";
          description = "Home server and Ojuny manuals";
          port = cfg.port;
          protocol = "http";
          hostName = cfg.hostName;
          publicHost = cfg.publicHost;
          expose = if config.ojuny.proxy.enable then "proxy" else "direct";
          proxy.localOnly = true;
          dashboard.category = "System";
          health.path = "/";
        };
      };
    };
}
