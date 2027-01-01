; extends

(block_mapping_pair
  key: (flow_node) @_services
  value: (block_node
    (block_mapping
      (block_mapping_pair
        value: (block_node
          (block_mapping
            (block_mapping_pair
              key: (flow_node) @_key
              value: (flow_node
                (plain_scalar
                  (string_scalar) @injection.content))))))))
  (#eq? @_services "services")
  (#any-of? @_key "command" "entrypoint")
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_services
  value: (block_node
    (block_mapping
      (block_mapping_pair
        value: (block_node
          (block_mapping
            (block_mapping_pair
              key: (flow_node) @_key
              value: (flow_node
                [
                  (double_quote_scalar)
                  (single_quote_scalar)
                ] @injection.content)))))))
  (#eq? @_services "services")
  (#any-of? @_key "command" "entrypoint")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_services
  value: (block_node
    (block_mapping
      (block_mapping_pair
        value: (block_node
          (block_mapping
            (block_mapping_pair
              key: (flow_node) @_key
              value: (block_node
                (block_scalar) @injection.content)))))))
  (#eq? @_services "services")
  (#any-of? @_key "command" "entrypoint")
  (#lua-match? @injection.content "^[|>]%s")
  (#offset! @injection.content 0 1 0 0)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_services
  value: (block_node
    (block_mapping
      (block_mapping_pair
        value: (block_node
          (block_mapping
            (block_mapping_pair
              key: (flow_node) @_key
              value: (block_node
                (block_scalar) @injection.content)))))))
  (#eq? @_services "services")
  (#any-of? @_key "command" "entrypoint")
  (#lua-match? @injection.content "^[|>][-+]%s")
  (#offset! @injection.content 0 2 0 0)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_healthcheck
  value: (block_node
    (block_mapping
      (block_mapping_pair
        key: (flow_node) @_key
        value: (flow_node
          (plain_scalar
            (string_scalar) @injection.content)))))
  (#eq? @_healthcheck "healthcheck")
  (#eq? @_key "test")
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_healthcheck
  value: (block_node
    (block_mapping
      (block_mapping_pair
        key: (flow_node) @_key
        value: (flow_node
          [
            (double_quote_scalar)
            (single_quote_scalar)
          ] @injection.content))))
  (#eq? @_healthcheck "healthcheck")
  (#eq? @_key "test")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_healthcheck
  value: (block_node
    (block_mapping
      (block_mapping_pair
        key: (flow_node) @_key
        value: (block_node
          (block_scalar) @injection.content))))
  (#eq? @_healthcheck "healthcheck")
  (#eq? @_key "test")
  (#lua-match? @injection.content "^[|>]%s")
  (#offset! @injection.content 0 1 0 0)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_healthcheck
  value: (block_node
    (block_mapping
      (block_mapping_pair
        key: (flow_node) @_key
        value: (block_node
          (block_scalar) @injection.content))))
  (#eq? @_healthcheck "healthcheck")
  (#eq? @_key "test")
  (#lua-match? @injection.content "^[|>][-+]%s")
  (#offset! @injection.content 0 2 0 0)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_key
  value: (_
    [
      (flow_sequence
        .
        (flow_node) @_shell
        .
        (flow_node
          [
            (double_quote_scalar)
            (single_quote_scalar)
          ] @injection.content))
      (block_sequence
        .
        (block_sequence_item
          (flow_node) @_shell)
        .
        (block_sequence_item
          (flow_node
            [
              (double_quote_scalar)
              (single_quote_scalar)
            ] @injection.content)))
    ])
  (#eq? @_key "test")
  (#lua-match? @_shell "^[\"']?CMD%-SHELL[\"']?$")
  (#offset! @injection.content 0 1 0 -1)
  (#set! injection.include-children)
  (#set! injection.language "bash"))

(block_mapping_pair
  key: (flow_node) @_key
  value: (_
    (block_sequence
      .
      (block_sequence_item
        (flow_node) @_shell)
      .
      (block_sequence_item
        (flow_node
          (plain_scalar
            (string_scalar) @injection.content)))))
  (#eq? @_key "test")
  (#lua-match? @_shell "^[\"']?CMD%-SHELL[\"']?$")
  (#set! injection.language "bash"))
