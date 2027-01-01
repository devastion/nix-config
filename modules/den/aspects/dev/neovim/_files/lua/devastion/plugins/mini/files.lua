local lazy = require('devastion.utils.lazy')
local secret = require('devastion.utils.secret')
local util = require('devastion.utils')

local dotfiles = true

---@param entry { name: string }
---@return boolean
local function filter(entry)
  return dotfiles or not vim.startswith(entry.name, '.')
end

---@param split string
---@return fun()
local function open_in(split)
  return function()
    local files = require('mini.files')
    local entry = files.get_fs_entry()
    if not entry or entry.fs_type ~= 'file' then return end
    local target = files.get_explorer_state().target_window
    files.set_target_window(vim.api.nvim_win_call(target, function()
      vim.cmd(split)
      return vim.api.nvim_get_current_win()
    end))
    files.go_in({ close_on_file = true })
  end
end

---@param action fun(path: string)
---@return fun()
local function with_path(action)
  return function()
    local entry = require('mini.files').get_fs_entry()
    if entry then action(entry.path) end
  end
end

local keys = {
  {
    'g.',
    function()
      dotfiles = not dotfiles
      require('mini.files').refresh({ content = { filter = filter } })
    end,
    'Toggle dotfiles',
  },
  {
    'g~',
    with_path(function(path)
      vim.fn.chdir(vim.fs.dirname(path))
      vim.notify('Changed directory to ' .. vim.fs.dirname(path))
    end),
    'Set cwd',
  },
  { 'gX', with_path(vim.ui.open), 'Open with the system' },
  {
    'gy',
    with_path(function(path)
      vim.fn.setreg(vim.v.register, path)
    end),
    'Yank path',
  },
  { 'gs', open_in('belowright split'), 'Open in split' },
  { 'gv', open_in('belowright vertical split'), 'Open in vertical split' },
  { '<C-t>', open_in('tab split'), 'Open in tab' },
}

local function empty_trash()
  local trash = vim.fn.stdpath('data') .. '/mini.files/trash'
  local month_ago = os.time() - 30 * 24 * 60 * 60
  local old = {} ---@type string[]
  for name in vim.fs.dir(trash) do
    local path = vim.fs.joinpath(trash, name)
    local stat = vim.uv.fs_lstat(path)
    if stat and stat.ctime.sec < month_ago then old[#old + 1] = path end
  end
  if #old == 0 then return end
  vim.system(
    { 'xargs', '-0', 'rm', '-rf', '--' },
    { stdin = table.concat(old, '\0') }
  )
end

local load = lazy.load({ 'mini.nvim' }, function()
  require('mini.files').setup({
    mappings = {
      go_in = 'L',
      go_in_plus = 'l',
      go_out = 'H',
      go_out_plus = 'h',
    },
    content = { filter = filter },
    windows = {
      preview = true,
      width_focus = 30,
      width_nofocus = 20,
      width_preview = 60,
    },
    options = { permanent_delete = false, use_as_default_explorer = false },
  })

  local group = util.group('mini-files')
  vim.api.nvim_create_autocmd('User', {
    group = group,
    pattern = 'MiniFilesBufferCreate',
    desc = 'Set the keys of the file browser',
    callback = function(args)
      local opts = { buf = args.data.buf_id }
      local remap = { buf = args.data.buf_id, remap = true }
      util.map('n', '-', 'H', 'Go out of directory', remap)
      util.map('n', '<CR>', 'l', 'Go in entry plus', remap)
      for _, key in ipairs(keys) do
        util.map('n', key[1], key[2], key[3], opts)
      end
    end,
  })
  vim.api.nvim_create_autocmd('User', {
    group = group,
    pattern = 'MiniFilesBufferUpdate',
    desc = 'Hide secrets in the preview',
    callback = function(args)
      local buf = args.data.buf_id
      local path = vim.api.nvim_buf_get_name(buf):gsub('^minifiles://%d+/', '')
      if secret.matches(path) and vim.fn.isdirectory(path) == 0 then
        pcall(vim.treesitter.stop, buf)
        vim.bo[buf].syntax = ''
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { '-Secret-file-' })
      end
    end,
  })
  empty_trash()
end)

util.map('n', '<leader>e', function()
  load()
  require('mini.files').open(nil, false)
end, 'Browse files (cwd)')

util.map('n', '<leader>E', function()
  load()
  local file = vim.api.nvim_buf_get_name(0)
  require('mini.files').open(vim.uv.fs_stat(file) and file or nil, false)
end, 'Browse files (current file)')
