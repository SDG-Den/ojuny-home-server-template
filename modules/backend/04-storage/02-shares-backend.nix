{ ... }:

{
  flake.modules.nixos.system-shares-backend =
    { config, lib, ... }:
    let
      nfs = config.ojuny.shares.nfs;
      sftp = config.ojuny.shares.sftp;

      clients = if nfs.clients != "" then nfs.clients else "*";
      nfsGroups = lib.unique (
        map (share: share.group) (lib.filter (share: share.group != "") nfs.shares)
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
        ) nfs.shares
      );

      sftpGroups = lib.unique (
        map (share: share.group) (lib.filter (share: share.group != "") sftp.shares)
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

      options.ojuny.shares.sftp = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Allow share group members to log in over SFTP.";
        };

        root = lib.mkOption {
          type = lib.types.str;
          default = "/srv/share";
          description = "Chroot directory. Every SFTP share must live below it.";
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
                  description = "Make the share read-only for the group.";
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
          assertions =
            map (share: {
              assertion = share.path != "" && share.group != "";
              message = "Every NFS share needs a folder and a group.";
            }) nfs.shares
            ++ map (share: {
              assertion =
                share.path != ""
                && share.group != ""
                && lib.hasPrefix "${sftp.root}/" share.path;
              message = "Every SFTP share needs a folder below ${sftp.root} and a group.";
            }) sftp.shares;
        }

        (lib.mkIf nfs.enable {
          users.groups = lib.genAttrs nfsGroups (_: { });

          # Setgid keeps new files in the share's group.
          systemd.tmpfiles.rules = map (
            share: "d ${share.path} 2775 root ${share.group} -"
          ) nfs.shares;

          services.nfs.server = {
            enable = true;
            exports = nfsExports;
            # Fixed ports so the firewall can allow NFSv3 clients (macOS,
            # many file managers); NFSv4 only needs 2049.
            mountdPort = 4000;
            statdPort = 4001;
            lockdPort = 4002;
          };

          networking.firewall = lib.mkIf nfs.openFirewall {
            allowedTCPPorts = [ 111 2049 4000 4001 4002 ];
            allowedUDPPorts = [ 111 2049 4000 4001 4002 ];
          };
        })

        (lib.mkIf sftp.enable {
          users.groups = lib.genAttrs sftpGroups (_: { });

          systemd.tmpfiles.rules = [
            "d ${sftp.root} 0755 root root -"
          ] ++ map (
            share: "d ${share.path} ${if share.readOnly then "2750" else "2775"} root ${share.group} -"
          ) sftp.shares;

          # PAM's pam_unix is only generated when the global setting is true
          # (nixpkgs ties security.pam.services.sshd.unixAuth to it), so the
          # global value must be enabled and the Match block below narrows
          # where password login is offered.
          services.openssh.settings.PasswordAuthentication = lib.mkForce true;

          # Share members get an SFTP-only, chrooted session from trusted
          # networks; wheel members keep their shell.
          services.openssh.extraConfig = lib.mkIf (sftpGroups != [ ]) ''
            Match Group ${lib.concatStringsSep "," sftpGroups},!wheel Address 192.168.0.0/16,10.44.0.0/24,127.0.0.0/8,::1/128
              ChrootDirectory ${sftp.root}
              ForceCommand internal-sftp -d /
              PasswordAuthentication yes
              KbdInteractiveAuthentication yes
              AllowTcpForwarding no
              X11Forwarding no
              PermitTunnel no

            Match Address *,!192.168.0.0/16,!10.44.0.0/24,!127.0.0.0/8,!::1/128
              PasswordAuthentication no
          '';
        })
      ];
    };
}
