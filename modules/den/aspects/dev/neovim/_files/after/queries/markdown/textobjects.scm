; extends

(fenced_code_block
  (code_fence_content) @codeblock.inner) @codeblock.outer

(section
  .
  [
    (atx_heading)
    (setext_heading)
  ]) @section.outer

(section
  .
  [
    (atx_heading)
    (setext_heading)
  ]
  .
  (_) @section.inner
  .)

(section
  .
  [
    (atx_heading)
    (setext_heading)
  ]
  .
  (_) @section.inner
  (_) @section.inner
  .)
