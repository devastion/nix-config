vim.filetype.add({
  extension = { mdx = 'mdx' },
  filename = {
    ['.luarc.json'] = 'jsonc',
    ['compose.yaml'] = 'yaml.docker-compose',
    ['compose.yml'] = 'yaml.docker-compose',
    ['docker-compose.yaml'] = 'yaml.docker-compose',
    ['docker-compose.yml'] = 'yaml.docker-compose',
  },
  pattern = {
    ['.*/compose%.[%w%-_.]+%.ya?ml'] = 'yaml.docker-compose',
    ['.*/docker%-compose%.[%w%-_.]+%.ya?ml'] = 'yaml.docker-compose',
  },
})
