; extends

((comment) @injection.language
  .
  [
    (template_string)
    (string)
  ] @injection.content
  (#lua-match? @injection.language "^/%*%s*%l[%l%d_]*%s*%*/$")
  (#gsub! @injection.language "^/%*%s*(%l[%l%d_]*)%s*%*/$" "%1")
  (#not-match? @injection.content
    "\\v^[`'\"][[:space:]]*(SELECT|INSERT|UPDATE|DELETE|WITH|CREATE|ALTER|DROP)[[:space:]]")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children))

(call_expression
  function: (member_expression
    property: (property_identifier) @_method)
  arguments: (template_string) @injection.content
  (#any-of? @_method
    "$queryRaw" "$executeRaw" "$queryRawUnsafe" "$executeRawUnsafe")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "sql"))

(call_expression
  function: (member_expression
    property: (property_identifier) @_method)
  arguments: (arguments
    .
    [
      (template_string)
      (string)
    ] @injection.content)
  (#any-of? @_method
    "$queryRaw" "$executeRaw" "$queryRawUnsafe" "$executeRawUnsafe")
  (#not-match? @injection.content
    "\\v^[`'\"][[:space:]]*(SELECT|INSERT|UPDATE|DELETE|WITH|CREATE|ALTER|DROP)[[:space:]]")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "sql"))

([
  (template_string)
  (string)
] @injection.content
  (#match? @injection.content
    "\\v^[`'\"][[:space:]]*(SELECT|INSERT|UPDATE|DELETE|WITH|CREATE|ALTER|DROP)[[:space:]]")
  (#not-has-parent? @injection.content arguments call_expression)
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "sql"))

(call_expression
  function: (_) @_function
  arguments: (arguments
    [
      (template_string)
      (string)
    ] @injection.content)
  (#not-match? @_function "\\v(^|\\.)sql$")
  (#match? @injection.content
    "\\v^[`'\"][[:space:]]*(SELECT|INSERT|UPDATE|DELETE|WITH|CREATE|ALTER|DROP)[[:space:]]")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "sql"))
