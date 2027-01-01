; extends

([
  (lexical_declaration)
  (variable_declaration)
] @declaration.outer
  (#not-has-parent? @declaration.outer export_statement for_statement))

([
  (function_declaration)
  (generator_function_declaration)
  (class_declaration)
] @declaration.outer
  (#not-has-parent? @declaration.outer export_statement))

(export_statement) @declaration.outer
