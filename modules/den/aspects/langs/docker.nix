{
  langs.docker.treesitterParsers = "dockerfile";

  langs.docker.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.dockerfile-language-server
        pkgs.docker-compose-language-service
        pkgs.hadolint
      ];
      xdg.configFile."hadolint.yaml".source = (pkgs.formats.yaml { }).generate "hadolint.yaml" {
        failure-threshold = "warning";
      };
    };
}
