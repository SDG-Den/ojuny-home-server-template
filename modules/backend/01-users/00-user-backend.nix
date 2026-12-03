{ ... }:

{
  flake.modules.nixos.users-backend =
    { lib, ... }:
    {
      options.ojuny.primaryUser = lib.mkOption {
        type = lib.types.str;
        default = "user";
        description = "Primary interactive account. This account owns the installed flake and signs in to the panel.";
      };
    };
}
