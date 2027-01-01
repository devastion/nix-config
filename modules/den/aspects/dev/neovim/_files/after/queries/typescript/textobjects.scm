; extends

([
  (type_alias_declaration)
  (interface_declaration)
  (enum_declaration)
  (abstract_class_declaration)
] @declaration.outer
  (#not-has-parent? @declaration.outer export_statement))
