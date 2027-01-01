; extends

(fenced_code_block
  (info_string
    (language) @_language)
  (code_fence_content) @injection.content
  (#any-of? @_language "console" "shell-session" "env" "dotenv")
  (#set! injection.language "bash"))

(fenced_code_block
  (info_string
    (language) @_language)
  (code_fence_content) @injection.content
  (#eq? @_language "json5")
  (#set! injection.language "json"))
