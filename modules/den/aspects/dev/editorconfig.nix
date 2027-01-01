{
  dev.editorconfig.homeManager.editorconfig = {
    enable = true;
    settings = {
      "*" = {
        charset = "utf-8";
        end_of_line = "lf";
        indent_size = 2;
        indent_style = "space";
        insert_final_newline = true;
        max_line_length = 80;
        trim_trailing_whitespace = true;
      };
      "*.go" = {
        indent_size = 4;
        indent_style = "tab";
      };
      "{*.py,*.rs}".indent_size = 4;
      "{*.sh,*.bash,*.bats}" = {
        space_redirects = true;
        switch_case_indent = true;
      };
      "*.{patch,diff}".trim_trailing_whitespace = false;
      "*.md" = {
        max_line_length = "off";
        trim_trailing_whitespace = false;
      };
      "Makefile".indent_style = "tab";
    };
  };
}
