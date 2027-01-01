local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'nvim-treesitter' }, function()
  vim.treesitter.language.register('markdown', 'mdx')
end)

vim.o.foldmethod = 'expr'
vim.o.foldexpr = 'v:lua.vim.treesitter.foldexpr()'

vim.api.nvim_create_autocmd('FileType', {
  group = util.group('treesitter'),
  desc = 'Highlight and indent with Treesitter',
  callback = function(ev)
    load()
    local language = vim.treesitter.language.get_lang(ev.match)
    if not language or not vim.treesitter.language.add(language) then return end
    if not vim.treesitter.highlighter.active[ev.buf] then
      vim.treesitter.start(ev.buf, language)
    end
    if
      not vim.list_contains({ 'markdown', 'python', 'yaml' }, language)
      and #vim.treesitter.query.get_files(language, 'indents') > 0
    then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

return { load = load }
