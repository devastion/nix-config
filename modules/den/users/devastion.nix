{
  den,
  dev,
  git,
  langs,
  lib,
  network,
  security,
  shell,
  system,
  ...
}:
let
  repositoriesDir = "Repositories";
in
{
  den.users.devastion = {
    fullName = lib.mkDefault "Dimitar Banev";
    email = lib.mkDefault "48967408+devastion@users.noreply.github.com";
    inherit repositoriesDir;
    notesVault = "Notebook";
    viMode = true;
    gitIdentities.abinnovates = {
      directory = "${repositoriesDir}/abinnovates";
      email = "dimitar@abinnovates.com";
    };
    sshKeys.macbook = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMxOsHk3ks5Q0JFv3cYtQL8x//QyCjh6Uv6quNHWYSdf devastion";
  };

  den.aspects.devastion = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.p7zip
          pkgs.poppler-utils
          pkgs.yq-go
          pkgs.zip
          pkgs.zstd
        ];
        home.sessionVariables = {
          DISABLE_TELEMETRY = "1";
          DO_NOT_TRACK = "1";
        };
      };

    includes = [
      den.batteries.host-aspects
      den.batteries.primary-user
      (den.batteries.user-shell "zsh")

      langs.common
      langs.bash
      langs.lua
      langs.markdown
      langs.nix
      langs.python
      langs.yaml
      shell._
      dev.editorconfig
      dev.neovim
      dev.tmux
      network.ssh-client
      security.gpg
      system.xdg
      git._
    ];
  };
}
