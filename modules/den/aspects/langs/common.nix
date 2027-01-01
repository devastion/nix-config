{ lib, ... }:
let
  exclude = [
    "*.md"
    ".git"
    "node_modules"
    "build"
    "dist"
    "target"
    "public"
    "coverage"
    "vendor"
    "log"
    "tmp"
    "temp"
    ".direnv"
    ".devenv"
    ".venv"
    "__pycache__"
    ".next"
    ".cache"
    ".env*"
    "*.env"
    "*.key"
    "*.pem"
    "*.sops.*"
    "*.tfstate*"
    "*.tfvars*"
    ".ssh"
    "auth.json"
    "credentials.json"
    "secrets"
    "*secrets.json"
    "*secrets.toml"
    "*secrets.yaml"
    "*secrets.yml"
  ];
in
{
  langs.common = {
    treesitterParsers = [
      "json"
      "just"
      "toml"
      "zsh"
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.ast-grep
          pkgs.just
          pkgs.just-lsp
          pkgs.oxfmt
          pkgs.oxlint
          pkgs.shfmt
          pkgs.tailwindcss-language-server
          pkgs.taplo
          pkgs.typos
          pkgs.universal-ctags
          pkgs.vscode-langservers-extracted
        ];
        xdg.configFile."oxfmt/oxfmtrc.json".text = builtins.toJSON {
          printWidth = 80;
        };
        xdg.configFile."ctags/default.ctags".text = lib.concatLines (
          map (pattern: "--exclude=${pattern}") exclude
          ++ [
            "--extras=+f"
            "--fields=+ail"
            "--recurse=true"
            "--tag-relative=yes"
            "--totals=true"
          ]
        );
      };
  };
}
