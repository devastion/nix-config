; extends

((comment) @injection.language
  .
  [
    (expression_list
      .
      [
        (raw_string_literal)
        (interpreted_string_literal)
      ] @injection.content)
    (raw_string_literal) @injection.content
    (interpreted_string_literal) @injection.content
  ]
  (#lua-match? @injection.language "^/%*%s*%l[%l%d_]*%s*%*/$")
  (#gsub! @injection.language "^/%*%s*(%l[%l%d_]*)%s*%*/$" "%1")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children))
