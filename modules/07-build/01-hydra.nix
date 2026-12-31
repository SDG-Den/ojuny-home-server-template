/*
  @menu
  displayname = "Hydra";
  icon = "applications-development-symbolic";
  order = 10;
  description = "Hydra build server and declarative jobsets";
  category = "07-Build";
*/

{ self, ... }:

{
  flake.modules.nixos.system-hydra =
    { config, ... }:
    {
      imports = [ self.modules.nixos.system-hydra-backend ];

      config = {
        # @option widget = "switch"; label = "Enable Hydra"; group = "Hydra";
        ojuny.build.hydra.enable = true;

        # @option widget = "spin"; label = "Port"; group = "Hydra"; min = 1; max = 65535;
        ojuny.build.hydra.port = 3000;

        # @option widget = "text"; label = "Subdomain"; group = "Hydra"; description = "Subdomain label. The internal FQDN is <subdomain>.<server-hostname>.<top-level-domain>.";
        ojuny.build.hydra.hostName = "hydra";

        # @option widget = "dropdown"; label = "Exposure"; group = "Hydra"; choices = [ "proxy" "direct" ]; description = "Proxy requires the reverse proxy page to be enabled.";
        ojuny.build.hydra.expose = "proxy";

        # @option widget = "text"; label = "Admin password hash"; group = "Hydra"; advanced = true;
        ojuny.build.hydra.adminPasswordHash = "!";

        # @option widget = "spin"; label = "Max jobs"; group = "Queue"; min = 0; max = 1024; description = "Zero uses dynamic PSI scheduling.";
        ojuny.build.hydra.maxJobs = 0;

        # @option widget = "spin"; label = "Max output size"; group = "Queue"; min = 0; unit = "bytes";
        ojuny.build.hydra.maxOutputSize = 0;

        # @option widget = "spin"; label = "Minimum disk free"; group = "Queue"; min = 0; unit = "GiB";
        ojuny.build.hydra.minimumDiskFree = 20;

        # @option widget = "spin"; label = "Minimum disk free, evaluator"; group = "Queue"; min = 0; unit = "GiB";
        ojuny.build.hydra.minimumDiskFreeEvaluator = 10;

        # @option widget = "switch"; label = "Use substitutes"; group = "Queue";
        ojuny.build.hydra.useSubstitutes = true;

        # @option widget = "table-list"; label = "Jobsets"; columns = [ "name" "flake" "branch" "checkinterval" "enabled" ]; columnTypes = [ "str" "str" "str" "int" "bool" ]; addLabel = "Add jobset"; firstValueEditable = true; group = "Jobsets"; description = "Default builds ojuny-template. Replace the flake to test a fork. Branch is optional and uses the flake default when empty. The name is the jobset identifier.";
        ojuny.build.hydra.jobsets = [
          {
            "name" = "ojuny-template";
            "flake" = "github:ojuny-project/ojuny-template";
            "branch" = "main";
            "checkinterval" = 300;
            "enabled" = true;
            "keepnr" = 3;
            "schedulingshares" = 100;
          }
          {
            "name" = "my-template";
            "flake" = "github:SDG-Den/ojuny-test-x570";
            "branch" = "main";
            "checkinterval" = 300;
            "enabled" = true;
          }
          {
            "name" = "noodle";
            "flake" = "github:NoodleOf1KStrands/nooligy";
            "branch" = "PC";
            "checkinterval" = 300;
            "enabled" = true;
          }
        ];
      };
    };
}
