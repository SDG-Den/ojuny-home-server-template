{ ... }:

{
  flake.modules.nixos.system-configuration-backend =
    { lib, ... }:
    {
      options.ojuny.repoPath = lib.mkOption {
        type = lib.types.str;
        default = "repos/nix-flake";
        description = "Path to the installed flake, relative to the primary user's home or absolute.";
      };

      options.ojuny.patches = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Automatically import patch- modules placed in the repository.";
      };
    };
}
