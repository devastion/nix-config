; extends

((comment) @injection.language
  .
  [
    (expression_list
      .
      (string
        content: (string_content) @injection.content))
    (string
      content: (string_content) @injection.content)
    (field
      value: (string
        content: (string_content) @injection.content))
  ]
  (#lua-match? @injection.language "^%-%-%[%[%s*%l[%l%d_]*%s*%]%]$")
  (#gsub! @injection.language "^%-%-%[%[%s*(%l[%l%d_]*)%s*%]%]$" "%1")
  (#set! injection.include-children))
