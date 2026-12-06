{ self, ... }:

{
  flake.modules.nixos.system-ojuny-server =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (pkgs.writeShellApplication {
          name = "ojuny-server";
          runtimeInputs = with pkgs; [
            coreutils
            gnugrep
            gnused
            openssl
            systemd
            sudo
          ];
          text = builtins.readFile ./ojuny-server.sh;
        })
      ];
    };
}
