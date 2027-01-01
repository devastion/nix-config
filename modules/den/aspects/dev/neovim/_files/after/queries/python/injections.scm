; extends

((comment) @injection.language
  .
  [
    (expression_statement
      (assignment
        right: (string
          (string_content) @injection.content)))
    (block
      .
      (expression_statement
        (assignment
          right: (string
            (string_content) @injection.content))))
  ]
  (#match? @injection.language
    "\\v^#\\s*(bash|css|graphql|html|javascript|json|lua|markdown|regex|sql|toml|xml|yaml)\\s*$")
  (#gsub! @injection.language "^#%s*(%l[%l%d_]*)%s*$" "%1"))

((comment) @injection.language
  .
  [
    (expression_statement
      (assignment
        right: (string
          (string_content) @injection.content)))
    (block
      .
      (expression_statement
        (assignment
          right: (string
            (string_content) @injection.content))))
  ]
  (#lua-match? @injection.language "^#%s*language=%s*[%w%p]+%s*$")
  (#gsub! @injection.language "^#%s*language=%s*([%w%p]+)%s*$" "%1"))
