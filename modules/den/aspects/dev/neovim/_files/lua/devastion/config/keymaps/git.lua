local git = require('devastion.utils.git')
local map = require('devastion.utils').map

map('n', '<leader>gA', function()
  git.run({ 'add', '--all' }, 'Staged all changes')
end, 'Stage all (repo)')
map('n', '<leader>gR', function()
  git.run({ 'reset', '--quiet', '--', ':/' }, 'Unstaged all changes')
end, 'Unstage all (repo)')
