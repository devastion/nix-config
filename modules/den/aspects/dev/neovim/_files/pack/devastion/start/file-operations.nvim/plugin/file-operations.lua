---@param mode string
---@param lhs string
---@param rhs string
---@param desc string
local function map(mode, lhs, rhs, desc)
  vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end

---@param name string
---@return table
local function part(name)
  return require('file-operations.' .. name)
end

---@param kind 'file'|'dir'
---@param in_cwd? boolean
---@return fun(lead: string): string[]
local function complete(kind, in_cwd)
  return function(lead)
    local common = part('common')
    local dir = in_cwd and vim.fn.getcwd() or common.buffer_dir()
    return common.complete(lead, dir, kind)
  end
end

local actions = {
  { 'n', 'CreateNewFile', 'create', 'new_file', 'New file', 'file' },
  {
    'N',
    'CreateNewFileInFolder',
    'create',
    'new_in_cwd',
    'New file in cwd',
    'file',
    true,
  },
  { 'd', 'DuplicateFile', 'create', 'duplicate', 'Duplicate file', 'file' },
  { 'r', 'RenameFile', 'rename', 'rename_file', 'Rename file', 'file' },
  {
    'm',
    'MoveToFolderInCwd',
    'rename',
    'move',
    'Move file to directory',
    'dir',
    true,
  },
  {
    'M',
    'MoveAndRenameFile',
    'rename',
    'move_as',
    'Move and rename file',
    'file',
    true,
  },
  { 'D', 'TrashFile', 'trash', 'trash', 'Trash file' },
  { 'x', 'ChmodX', 'file', 'make_executable', 'chmod +x' },
  { 'e', 'ShowInSystemExplorer', 'file', 'reveal', 'Reveal in file manager' },
  { 'v', 'DiffSaved', 'file', 'diff_saved', 'Diff with saved file' },
}

for _, action in ipairs(actions) do
  local key, command, name, call, desc, kind, in_cwd = unpack(action)
  vim.api.nvim_create_user_command(command, function(args)
    part(name)[call](args.args)
  end, {
    desc = desc,
    nargs = kind and '?' or 0,
    complete = kind and complete(kind, in_cwd) or nil,
  })
  map('n', '<leader>F' .. key, '<Cmd>' .. command .. '<CR>', desc)
end

vim.api.nvim_create_user_command('MoveSelectionToNewFile', function(args)
  part('create').move_lines(args.line1, args.line2, args.args)
end, {
  range = true,
  nargs = '?',
  complete = complete('file'),
  desc = 'Move selection to a new file',
})
map(
  'x',
  '<leader>Fs',
  ':MoveSelectionToNewFile<CR>',
  'Move selection to a new file'
)
