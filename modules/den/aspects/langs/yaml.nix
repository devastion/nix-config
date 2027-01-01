{
  langs.yaml.treesitterParsers = "yaml";

  langs.yaml.homeManager =
    { pkgs, ... }:
    let
      yamlFormat = pkgs.formats.yaml { };
    in
    {
      home.packages = [
        pkgs.yaml-language-server
        pkgs.yamlfmt
        pkgs.yamllint
      ];
      xdg.configFile = {
        "yamlfmt/yamlfmt.yaml".source = yamlFormat.generate "yamlfmt.yaml" {
          line_ending = "lf";
          gitignore_excludes = true;
          regex_exclude = [ "^\\$ANSIBLE_VAULT;" ];
          formatter = {
            include_document_start = true;
            max_line_length = 80;
            retain_line_breaks_single = true;
            scan_folded_as_literal = true;
            trim_trailing_whitespace = true;
            eof_newline = true;
          };
        };
        "yamllint/config".source = yamlFormat.generate "yamllint.yaml" {
          extends = "default";
          rules = {
            braces.max-spaces-inside = 1;
            comments.min-spaces-from-content = 1;
            comments-indentation = "disable";
            document-start.present = true;
            indentation.spaces = 2;
            octal-values = {
              forbid-explicit-octal = true;
              forbid-implicit-octal = true;
            };
            truthy.check-keys = false;
          };
        };
      };
    };
}
