{ self, inputs, ... }:

{
  flake.modules.nixos.system-configuration-backend =
    { config, lib, pkgs, ... }:
    let
      primary = config.users.users.${config.ojuny.primaryUser};
      repoPath =
        if lib.hasPrefix "/" config.ojuny.repoPath then
          config.ojuny.repoPath
        else
          "${primary.home}/${config.ojuny.repoPath}";
    in
    {
      options.ojuny.repoPath = lib.mkOption {
        type = lib.types.str;
        default = "repos/nix-flake";
        description = "Path to the installed flake, relative to the primary user's home or absolute.";
      };

      options.ojuny.flakeUpstream = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Upstream repository URL declared by this template. Projected to /etc/ojuny/flake-upstream when non-empty; every template sets its own value in its generated configuration module.";
      };

      options.ojuny.patches = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Automatically import patch- modules placed in the repository.";
      };

      config = {
        environment.systemPackages = [
          inputs.ojuny-cli.packages.${pkgs.stdenv.hostPlatform.system}.ojuny-cli
          inputs.ojuny-cli.packages.${pkgs.stdenv.hostPlatform.system}.ojuny-patches-cli
        ];

        environment.variables = {
          OJUNY_REPO_PATH = repoPath;
          OJUNY_FLAKE = repoPath;
        };

        environment.etc."ojuny/flake-path".text = repoPath;
        environment.etc."ojuny/flake-upstream" = lib.mkIf (config.ojuny.flakeUpstream != "") {
          text = config.ojuny.flakeUpstream + "\n";
          mode = "0644";
        };
        environment.etc."ojuny/flake-source".source = self.outPath;
      };
    };
}
