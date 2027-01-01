(if_statement
  condition: (_)? @context.final) @context

(elseif_statement
  condition: (_)? @context.final) @context

(else_statement) @context

(function_definition
  (function_declaration) @context.final) @context

(while_loop
  condition: (_)? @context.final) @context

(for_loop
  iter: (_)? @context.final) @context

(try_statement) @context
