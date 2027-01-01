local lazy = require('devastion.utils.lazy')

vim.g.render_markdown_config = {
  file_types = { 'markdown', 'mdx' },
  heading = { sign = false },
  code = { sign = false, width = 'block', left_pad = 1, right_pad = 1 },
  pipe_table = { preset = 'round' },
}
local load = lazy.load({ 'render-markdown.nvim' })
lazy.on('render-markdown', 'FileType', load, { 'markdown', 'mdx' })
