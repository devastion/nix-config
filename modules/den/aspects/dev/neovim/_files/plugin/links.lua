local task = require('devastion.utils.task')
local util = require('devastion.utils')
local warn = util.warn

local npm = 'https://www.npmjs.com/package/'
local sections = {
  dependencies = true,
  devDependencies = true,
  optionalDependencies = true,
  peerDependencies = true,
}

---@type table<string, fun(spec: string): string?>
local schemes = {
  npm = function(spec)
    local name, version = spec:match('^(@?[^@]+)@?(.*)$')
    if
      not name
      or not (name:find('^@[^/]+/[^/]+$') or name:find('^[^@/]+$'))
    then
      return
    end
    version = version:match('^[^/]*')
    local exact = version:find('^%d+%.%d+%.%d')
    return npm .. name .. (exact and '/v/' .. version or '')
  end,
  github = function(spec)
    local project, ref = spec:match('^([^/@]+/[^/@]+)[/@]?(.*)$')
    if not project then return end
    local tree = ref ~= '' and '/tree/' .. ref or ''
    return 'https://github.com/' .. project .. tree
  end,
}

---@param pair? TSNode
---@return string?
local function key_of(pair)
  local key = pair and pair:type() == 'pair' and pair:field('key')[1]
  if not key then return end
  return (vim.treesitter.get_node_text(key, 0):gsub('^"(.*)"$', '%1'))
end

---@return string?
local function dependency()
  if vim.fs.basename(vim.api.nvim_buf_get_name(0)) ~= 'package.json' then
    return
  end
  local parser = vim.treesitter.get_parser(0, 'json', { error = false })
  if not parser then return end
  parser:parse()
  local node = vim.treesitter.get_node({
    lang = 'json',
    ignore_injections = true,
  })
  while node and node:type() ~= 'pair' do
    node = node:parent()
  end
  local value = node and node:field('value')[1]
  if value and vim.treesitter.get_node_text(value, 0):find('://', 1, true) then
    return
  end
  local object = node and node:parent()
  local section = object and object:parent()
  local root = section and section:parent()
  local document = root and root:parent()
  if
    sections[key_of(section)]
    and document
    and document:type() == 'document'
  then
    return npm .. key_of(node)
  end
end

---@return string?
local function resolve()
  local line, col = vim.api.nvim_get_current_line(), vim.fn.col('.')
  for first, scheme, spec, stop in
    line:gmatch('()%f[%w](%l+):([%w@/_.~^+*%-]+)()')
  do
    if first <= col and col < stop and schemes[scheme] then
      return schemes[scheme]((spec:gsub('[./]+$', '')))
    end
  end
  return dependency()
end

local native = vim.fn.maparg('gx', 'n', false, true).callback
util.map('n', 'gx', function()
  local url = resolve()
  if not url then return native() end
  local _, problem = vim.ui.open(url)
  if problem then vim.notify(problem, vim.log.levels.ERROR) end
end, 'Open the link, package or file under the cursor')

---@param text string
local function copy(text)
  vim.fn.setreg('+', text)
  vim.notify('Copied ' .. text)
end

---@return string?
local function current_file()
  local path = vim.api.nvim_buf_get_name(0)
  if path ~= '' and vim.bo.buftype == '' then return path end
  warn('This buffer has no file')
end

for key, item in pairs({
  r = { ':.', '%s', 'Copy relative path' },
  R = { ':.', '%s:%d', 'Copy relative path with line' },
  a = { ':p', '%s', 'Copy absolute path' },
  A = { ':p', '%s:%d', 'Copy absolute path with line' },
  n = { ':t', '%s', 'Copy file name' },
}) do
  util.map('n', '<leader>y' .. key, function()
    local path = current_file()
    if not path then return end
    copy(item[2]:format(vim.fn.fnamemodify(path, item[1]), vim.fn.line('.')))
  end, item[3])
end

---@param remote string
---@return string? site
---@return string? project
local function parse(remote)
  local scheme, rest = remote:match('^(%a[%w+.-]*)://(.+)$')
  local address = (rest or remote):gsub('^[^/@]*@', ''):gsub('%.git/*$', '')
  local http = scheme and scheme:find('^https?$')
  local host, project = address:match(
    http and '^([^/]+)/+(.+)$'
      or scheme and '^([^:/]+)[^/]*/+(.+)$'
      or '^([^:/]+):/*(.+)$'
  )
  return host and ('%s://%s'):format(http and scheme or 'https', host), project
end

---@async
---@param path string
---@param first integer
---@param last integer
---@param permalink boolean
---@return string?
local function link_to(path, first, last, permalink)
  ---@async
  ---@param ... string
  ---@return string?
  local function git(...)
    local command = { 'git', '-C', vim.fs.dirname(path), ... }
    local result = task.system(command, { text = true })
    local output = result.stdout:gsub('[%z\n]+$', '')
    return result.code == 0 and output ~= '' and output or nil
  end

  local file = git('ls-files', '-z', '--full-name', '--', path)
  local ref = not permalink and git('symbolic-ref', '--short', 'HEAD')
    or git('rev-parse', 'HEAD')
  if not (file and ref) then
    warn('Git does not track this file')
    return
  end
  local remote = git('remote', 'get-url', 'origin')
  local site, project = parse(remote or '')
  local gitlab = site and site:find('gitlab', 1, true)
  if not site or not (gitlab or site:find('github', 1, true)) then
    warn('The remote "origin" is not on GitHub or GitLab')
    return
  end
  local range = first < last and (gitlab and '-%d' or '-L%d'):format(last) or ''
  return ('%s/%s/%s/%s/%s#L%d%s'):format(
    site,
    project,
    gitlab and '-/blob' or 'blob',
    vim.uri.encode(ref),
    vim.uri.encode(file),
    first,
    range
  )
end

---@param permalink boolean
---@param use fun(url: string)
local function with_link(permalink, use)
  local path = current_file()
  if not path then return end
  path = vim.uv.fs_realpath(path) or path
  local first, last = vim.fn.line('v'), vim.fn.line('.')
  vim.cmd.normal({ '\27', bang = true })
  if first > last then
    first, last = last, first
  end
  task.start('link', function()
    local url = link_to(path, first, last, permalink)
    if url then use(url) end
  end)
end

util.map({ 'n', 'x' }, '<leader>yg', function()
  with_link(false, copy)
end, 'Copy link to the lines on the branch')
util.map({ 'n', 'x' }, '<leader>yG', function()
  with_link(true, copy)
end, 'Copy link to the lines in this commit')
util.map({ 'n', 'x' }, '<leader>gO', function()
  with_link(true, function(url)
    local _, problem = vim.ui.open(url)
    if problem then warn(problem) end
  end)
end, 'Open the file on GitHub or GitLab')
