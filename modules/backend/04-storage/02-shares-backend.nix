{ ... }:

{
  flake.modules.nixos.system-shares-backend =
    { config, lib, ... }:
    let
      cfg = config.ojuny.shares.nfs;
      clients = if cfg.clients != "" then cfg.clients else "*";
      shares = cfg.shares;
      groups = lib.unique (
        map (share: share.group) (lib.filter (share: share.group != "") shares)
      );

      exportOptions =
        share:
        [ (if share.readOnly then "ro" else "rw") "sync" "no_subtree_check" "root_squash" ];

      nfsExports = lib.listToAttrs (
        map (
          share:
          lib.nameValuePair share.path {
            ${clients} = exportOptions share;
          }
        ) shares
      );
    in
    {
      options.ojuny.shares.nfs = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run the NFS server.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open the NFS port.";
        };

        clients = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "Networks allowed to mount the shares. Empty allows any client.";
        };

        shares = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                path = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Shared folder.";
                };

                group = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Group that may access the share. Created automatically.";
                };

                readOnly = lib.mkOption {
                  type = lib.types.bool;
                  default = false;
                  description = "Export the share read-only.";
                };
              };
            }
          );
          default = [ ];
          description = "Shared folders.";
        };
      };

      config = lib.mkMerge [
        {
          assertions = map (share: {
            assertion = share.path != "" && share.group != "";
            message = "Every share needs a folder and a group.";
          }) shares;
        }

        (lib.mkIf cfg.enable {
          users.groups = lib.genAttrs groups (_: { });

          # Setgid keeps new files in the share's group.
          systemd.tmpfiles.rules = map (
            share: "d ${share.path} 2775 root ${share.group} -"
          ) shares;

          services.nfs.server = {
            enable = true;
            exports = nfsExports;
            # Fixed ports so the firewall can allow NFSv3 clients (macOS,
            # many file managers); NFSv4 only needs 2049.
            mountdPort = 4000;
            statdPort = 4001;
            lockdPort = 4002;
          };

          networking.firewall = lib.mkIf cfg.openFirewall {
            allowedTCPPorts = [ 111 2049 4000 4001 4002 ];
            allowedUDPPorts = [ 111 2049 4000 4001 4002 ];
          };
        })
      ];
    };
}
