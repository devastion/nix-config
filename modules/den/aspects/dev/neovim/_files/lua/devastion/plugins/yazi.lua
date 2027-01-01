local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local load = lazy.load({ 'plenary.nvim', 'yazi.nvim' }, function()
  require('devastion.plugins.fzf').load()
  require('devastion.plugins.grug-far')()
  require('yazi').setup({
    keymaps = { open_and_pick_window = false },
    integrations = {
      grep_in_directory = 'fzf-lua',
      grep_in_selected_files = 'fzf-lua',
      resolve_relative_path_implementation = function(args)
        return vim.fs.relpath(args.source_dir, args.selected_file)
          or args.selected_file
      end,
    },
  })
end)

util.map('n', '<leader>-', function()
  load()
  require('yazi').yazi()
end, 'Yazi (current file)')

util.map('n', '<leader>_', function()
  load()
  require('yazi').yazi(nil, vim.fn.getcwd())
end, 'Yazi (cwd)')
