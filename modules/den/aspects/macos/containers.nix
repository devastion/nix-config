{
  macos.containers.homeManager =
    { config, pkgs, ... }:
    {
      home = {
        packages = [
          pkgs.ctop
          pkgs.docker-buildx
          pkgs.docker-client
          pkgs.docker-compose
          pkgs.docker-credential-helpers
        ];
        sessionVariables = {
          COLIMA_SAVE_CONFIG = "false";
          COMPOSE_MENU = "false";
          DOCKER_CLI_HINTS = "false";
        };
      };
      programs.docker-cli = {
        enable = true;
        settings.credsStore = "osxkeychain";
      };
      services.colima = {
        enable = true;
        package = pkgs.colima.override { krunkit = null; };
        colimaHomeDir = "${config.xdg.stateHome}/colima";
        limaHomeDir = "${config.xdg.dataHome}/lima";
        profiles.default = {
          isActive = true;
          setDockerHost = true;
          settings = {
            vmType = "vz";
            mountType = "virtiofs";
            cpu = 4;
            memory = 8;
            disk = 60;
            rosetta = true;
            mounts = [
              {
                location = "${config.home.homeDirectory}/Projects";
                writable = true;
              }
            ];
            docker = {
              log-driver = "json-file";
              log-opts = {
                "max-size" = "10m";
                "max-file" = "3";
              };
            };
          };
        };
      };
    };
}
