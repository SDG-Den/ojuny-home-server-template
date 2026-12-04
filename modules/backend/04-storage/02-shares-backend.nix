{ ... }:

{
  flake.modules.nixos.system-shares-backend =
    { config, lib, ... }:
    let
      nfs = config.ojuny.shares.nfs;
      smb = config.ojuny.shares.smb;

      nfsExports = lib.listToAttrs (
        map (
          share:
          lib.nameValuePair share.path (
            lib.listToAttrs (
              map (
                client:
                lib.nameValuePair client (lib.filter (value: value != "") (lib.splitString " " share.options))
              ) (lib.filter (value: value != "") (lib.splitString " " share.clients))
            )
          )
        ) nfs.exports
      );

      smbShares = lib.listToAttrs (
        map (
          share:
          lib.nameValuePair share.name {
            path = share.path;
            browseable = "yes";
            "read only" = if share.readOnly then "yes" else "no";
            "valid users" = lib.filter (value: value != "") (lib.splitString " " share.users);
          }
        ) smb.shares
      );

      paths = lib.unique (
        map (share: share.path) (nfs.exports ++ smb.shares)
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

        exports = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                path = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Exported path.";
                };

                clients = lib.mkOption {
                  type = lib.types.str;
                  default = "*";
                  description = "Space-separated client addresses or ranges.";
                };

                options = lib.mkOption {
                  type = lib.types.str;
                  default = "rw,sync,no_subtree_check";
                  description = "Space-separated export options.";
                };
              };
            }
          );
          default = [ ];
          description = "NFS exports.";
        };
      };

      options.ojuny.shares.smb = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Run the SMB server.";
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Open SMB ports.";
        };

        shares = lib.mkOption {
          type = lib.types.listOf (
            lib.types.submodule {
              options = {
                name = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Share name.";
                };

                path = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Shared path.";
                };

                users = lib.mkOption {
                  type = lib.types.str;
                  default = "";
                  description = "Space-separated users allowed to access the share.";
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
          description = "SMB shares.";
        };
      };

      config = {
        assertions =
          map (share: {
            assertion = share.path != "";
            message = "Every NFS export needs a path.";
          }) nfs.exports
        ++ map (share: {
          assertion = share.path != "" && share.name != "" && share.users != "";
          message = "Every SMB share needs a name, a path and at least one user.";
        }) smb.shares;

      systemd.tmpfiles.rules = map (path: "d ${path} 0775 root root -") paths;

      services.nfs.server = lib.mkIf nfs.enable {
        enable = true;
        exports = nfsExports;
      };

      networking.firewall = lib.mkIf (nfs.enable && nfs.openFirewall) {
        allowedTCPPorts = [ 2049 ];
        allowedUDPPorts = [ 2049 ];
      };

      services.samba = lib.mkIf smb.enable {
        enable = true;
        openFirewall = smb.openFirewall;
        settings = {
          global = {
            workgroup = "WORKGROUP";
            "server string" = "Ojuny Home Server";
            "invalid users" = [ "root" ];
          };
        } // smbShares;
      };
      };
    };
}
