; extends

((block_comment) @injection.language
  .
  (string_literal) @injection.content
  (#lua-match? @injection.language "^/%*%s*%l[%l%d_]*%s*%*/$")
  (#gsub! @injection.language "^/%*%s*(%l[%l%d_]*)%s*%*/$" "%1")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children))

((block_comment) @injection.language
  .
  (raw_string_literal
    (string_content) @injection.content)
  (#lua-match? @injection.language "^/%*%s*%l[%l%d_]*%s*%*/$")
  (#gsub! @injection.language "^/%*%s*(%l[%l%d_]*)%s*%*/$" "%1"))
