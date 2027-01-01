; extends

(expression_statement
  (assignment)) @declaration.outer

(type_alias_statement) @declaration.outer

(decorated_definition) @declaration.outer

([
  (class_definition)
  (function_definition)
] @declaration.outer
  (#not-has-parent? @declaration.outer decorated_definition))
