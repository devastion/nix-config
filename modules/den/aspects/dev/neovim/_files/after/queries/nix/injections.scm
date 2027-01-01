; extends

(binding
  attrpath: (attrpath
    (identifier) @_path .)
  expression: [
    (string_expression
      (string_fragment) @injection.content)
    (indented_string_expression
      (string_fragment) @injection.content)
    (apply_expression
      argument: (indented_string_expression
        (string_fragment) @injection.content))
  ]
  (#any-of? @_path "extraConfigLua" "extraLuaConfig" "initLua")
  (#set! injection.language "lua")
  (#set! injection.combined))

(binding
  attrpath: (attrpath
    (identifier) @_path .)
  expression: [
    (string_expression
      (string_fragment) @injection.content)
    (indented_string_expression
      (string_fragment) @injection.content)
    (apply_expression
      argument: (indented_string_expression
        (string_fragment) @injection.content))
  ]
  (#any-of? @_path
    "initExtra" "interactiveShellInit" "loginShellInit" "shellHook")
  (#set! injection.language "bash")
  (#set! injection.combined))
