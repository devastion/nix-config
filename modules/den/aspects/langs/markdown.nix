{
  langs.markdown.treesitterParsers = [
    "markdown"
    "markdown_inline"
  ];

  langs.markdown.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        pkgs.marksman
        (pkgs.mdformat.withPlugins (plugins: [
          plugins.mdformat-frontmatter
          plugins.mdformat-gfm
          plugins.mdformat-toc
        ]))
        pkgs.markdownlint-cli2
      ];
    };
}
