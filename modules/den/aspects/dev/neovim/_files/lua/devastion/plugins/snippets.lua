local util = require('devastion.utils')

---@class devastion.Snippet
---@field prefix string
---@field name string
---@field body string
---@field filetypes string

---@param path string
---@param filetypes string[]
---@return devastion.Snippet[]
local function read(path, filetypes)
  local entries = {} ---@type devastion.Snippet[]
  for name, snippet in pairs(vim.json.decode(vim.fn.readblob(path))) do
    entries[#entries + 1] = {
      name = name,
      prefix = vim.iter({ snippet.prefix }):flatten():join(', '),
      body = vim.iter({ snippet.body }):flatten():join('\n'),
      filetypes = table.concat(filetypes, ', '),
    }
  end
  return entries
end

---@param filetype? string
local function pick(filetype)
  require('devastion.plugins.blink')()
  local expect = util.expect
  local source = require('blink.cmp.sources.snippets.default.registry')
  if not expect('blink.cmp snippet registry.new', source.new, 'function') then
    return
  end
  local registry = source.new({})
  if
    not (
      expect('blink.cmp snippet registry.registry', registry.registry, 'table')
      and expect(
        'blink.cmp snippet registry:expand_vars',
        registry.expand_vars,
        'function'
      )
    )
  then
    return
  end
  local files = vim.defaulttable() ---@type table<string, string[]>
  for language, paths in vim.spairs(registry.registry) do
    if not filetype or language == filetype or language == 'all' then
      for _, path in ipairs(paths) do
        table.insert(files[path], language)
      end
    end
  end
  local snippets = vim.iter(files):map(read):totable()
  snippets = vim.iter(snippets):flatten():totable()
  table.sort(snippets, function(a, b)
    return a.filetypes .. a.prefix .. a.name < b.filetypes .. b.prefix .. b.name
  end)

  vim.ui.select(snippets, {
    prompt = 'Snippets: ',
    format_item = function(item)
      return ('%-24s %s [%s]'):format(item.prefix, item.name, item.filetypes)
    end,
    preview_item = function(item)
      local buf = vim.api.nvim_create_buf(false, true)
      vim.bo[buf].bufhidden = 'wipe'
      local lines = vim.split(item.body, '\n')
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
      return { buf = buf }
    end,
  }, function(item)
    if not item then return end
    vim.snippet.expand(registry:expand_vars(item.body, vim.uv.hrtime()))
  end)
end

util.map('n', '<leader>fs', function()
  pick()
end, 'Snippets')
util.map('n', '<leader>fS', function()
  pick(vim.bo.filetype)
end, 'Snippets for this filetype')
