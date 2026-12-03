/*
  @menu
  displayname = "Docker";
  icon = "applications-system-symbolic";
  order = 50;
  description = "Docker daemon and declarative containers";
  category = "03-Services";
*/

{ self, ... }:

{
  flake.modules.nixos.system-docker =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-docker-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Docker"; group = "Docker";
        ojuny.docker.enable = false;

        # @option widget = "switch"; label = "Start on boot"; group = "Docker"; visibleWhen.path = "ojuny.docker.enable"; visibleWhen.equals = true;
        ojuny.docker.enableOnBoot = true;

        # @option widget = "switch"; label = "Add primary user to docker group"; group = "Docker"; visibleWhen.path = "ojuny.docker.enable"; visibleWhen.equals = true;
        ojuny.docker.addPrimaryUser = true;

        # @option widget = "switch"; label = "Automatic pruning"; group = "Pruning"; visibleWhen.path = "ojuny.docker.enable"; visibleWhen.equals = true;
        ojuny.docker.autoPrune = false;

        # @option widget = "text"; label = "Prune schedule"; group = "Pruning"; visibleWhen.path = "ojuny.docker.autoPrune"; visibleWhen.equals = true;
        ojuny.docker.pruneDates = "weekly";

        # @option widget = "docker"; label = "Containers"; group = "Containers"; description = "Declarative containers keyed by name.";
        ojuny.docker.containers = { };
      };
    };
}
