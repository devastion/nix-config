local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

---@param lines string[]
---@param marks { row: integer, col: integer, text: string }[]
---@param pos integer[]
---@return string[]
local function to_snippet(lines, marks, pos)
  for index = #marks, 1, -1 do
    local mark = marks[index]
    local row = mark.row - pos[1] + 1
    local line = lines[row]
    lines[row] = ('%s\1%d\1%s'):format(
      line:sub(1, mark.col),
      index,
      line:sub(mark.col + 1)
    )
  end
  return vim.tbl_map(function(line)
    return (
      line:gsub('[\\$}]', '\\%0'):gsub('\1(%d+)\1', function(index)
        return ('${%s:%s}'):format(index, marks[tonumber(index)].text)
      end)
    )
  end, lines)
end

local load = lazy.load({ 'neogen' }, function()
  local shell = vim.deepcopy(require('neogen.configurations.sh'))
  local php = vim.deepcopy(require('neogen.configurations.php'))
  for _, name in ipairs({ 'jsdoc', 'tsdoc' }) do
    local template = require('neogen.templates.' .. name)
    local opening = vim.tbl_get(template, 6, 2)
    if
      util.expect(
        ('neogen %s template, line 6'):format(name),
        opening,
        'string'
      )
    then
      table.insert(template, 7, { nil, ' * $1', { type = { 'func' } } })
      table.insert(template, 8, { nil, ' *', { type = { 'func' } } })
    end
  end
  require('neogen').setup({
    languages = { bash = shell, php = php, sh = shell, zsh = shell },
  })
  local snippet = require('neogen.snippet')
  if
    util.expect('neogen snippet.to_snippet', snippet.to_snippet, 'function')
  then
    snippet.to_snippet = to_snippet
  end
end)

local function write_comment()
  local neogen = require('neogen')
  local supported = neogen.match_commands()
  vim.cmd.normal({ 'g_', bang = true })
  for _, kind in ipairs({ 'func', 'class', 'type' }) do
    if vim.list_contains(supported, kind) then
      local lines, row = neogen.generate({ type = kind, return_snippet = true })
      local expand = vim.tbl_get(require('neogen.snippet'), 'engines', 'nvim')
      if
        lines and util.expect('neogen snippet.engines.nvim', expand, 'function')
      then
        expand(lines, { row, 0 })
        return
      end
    end
  end
  util.warn('Nothing to document here')
end

util.map('n', '<leader>cn', function()
  load()
  if vim.bo.filetype ~= 'zsh' then return write_comment() end
  vim.treesitter.language.register('bash', 'zsh')
  local ok, message = pcall(write_comment)
  vim.treesitter.language.register('zsh', 'zsh')
  if not ok then error(message, 0) end
end, 'Write a doc comment')
