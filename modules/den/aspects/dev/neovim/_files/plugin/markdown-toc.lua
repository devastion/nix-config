local util = require('devastion.utils')

local marker =
  '<!-- mdformat-toc start --slug=github --no-anchors --maxlevel=6 --minlevel=2 -->'

local heading = [[\%(^#\{1,6\}\s\+\S\|^\S.*\n^[=-]\+$\)]]

---@return boolean
local function outside_heading()
  local node = vim.treesitter.get_node({ ignore_injections = true })
  while node do
    if
      vim.list_contains(
        { 'fenced_code_block', 'minus_metadata', 'plus_metadata' },
        node:type()
      )
    then
      return true
    end
    node = node:parent()
  end
  return false
end

---@param flags string
local function jump(flags)
  local parser = vim.treesitter.get_parser(0, 'markdown')
  if parser then parser:parse() end
  for _ = 1, vim.v.count1 do
    if vim.fn.search(heading, flags, 0, 0, outside_heading) == 0 then break end
  end
end

vim.api.nvim_create_user_command('MDToc', function()
  local problem = vim.bo.filetype ~= 'markdown' and 'Not a Markdown file'
    or require('devastion.utils.secret').is_secret(0)
      and 'Secret files are not formatted'
  if problem then
    util.warn(problem)
    return
  end
  if vim.fn.search('^<!-- mdformat-toc start', 'nw') == 0 then
    vim.treesitter.get_parser(0, 'markdown'):parse()
    if outside_heading() then
      util.warn('Move out of the frontmatter or code')
      return
    end
    local row = vim.fn.line('.')
    vim.api.nvim_buf_set_lines(0, row, row, false, { '', marker, '' })
  end
  vim.cmd.Format()
end, { desc = 'Insert or refresh the table of contents' })

vim.api.nvim_create_autocmd('FileType', {
  group = util.group('markdown-toc'),
  pattern = { 'markdown', 'mdx' },
  desc = 'Jump between sections',
  callback = function(ev)
    util.map({ 'n', 'x', 'o' }, ']]', function()
      jump('sW')
    end, 'Next section', { buf = ev.buf })
    util.map({ 'n', 'x', 'o' }, '[[', function()
      jump('bsW')
    end, 'Previous section', { buf = ev.buf })
  end,
})
