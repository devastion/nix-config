local util = require('devastion.utils')

local lists = {
  { 'NerdIcons', '<leader>fi', 'Nerd icons', 'nerd_icons' },
  { 'Unicode', '<leader>fu', 'Unicode characters', 'unicode' },
  { 'Emoji', '<leader>fe', 'Emoji', 'emoji' },
  { 'Gitmoji', '<leader>fm', 'Gitmoji', 'gitmoji' },
}

for _, list in ipairs(lists) do
  local command, lhs, desc, file = unpack(list)

  vim.api.nvim_create_user_command(command, function()
    vim.ui.select(vim.fn.readfile(vim.env.NVIM_SYMBOLS .. '/' .. file), {
      prompt = desc,
      format_item = function(line)
        return (line:gsub('\t', '  ', 1))
      end,
    }, function(line)
      if line then
        vim.api.nvim_put({ line:match('^[^\t]+') }, 'c', true, true)
      end
    end)
  end, { desc = desc })

  util.map('n', lhs, '<Cmd>' .. command .. '<CR>', desc)
end
