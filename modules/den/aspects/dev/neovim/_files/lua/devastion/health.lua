local project = require('devastion.utils.project')

local report = vim.health
local health = {}

---@param name string
---@param command string
local function tool(name, command)
  if vim.fn.executable(command) == 1 then
    report.ok(name)
  else
    report.warn(('%s: %s is not installed'):format(name, command))
  end
end

---@param by_filetype table<string, string[]>
---@return string[]
local function names_in(by_filetype)
  local names = {} ---@type string[]
  for _, listed in pairs(by_filetype) do
    vim.list_extend(names, listed)
  end
  table.sort(names)
  return vim.fn.uniq(names) --[[@as string[] ]]
end

local function check_servers()
  report.start('Language servers')
  for file in vim.fs.dir(vim.fn.stdpath('config') .. '/lsp') do
    local name = file:match('^(.+)%.lua$')
    local command = name and vim.lsp.config[name].cmd
    if type(command) == 'table' then
      tool(name, command[1])
    elseif name then
      report.info(name .. ': finds its command when it starts')
    end
  end
end

---@param formatters table<string, string[]>
local function check_formatters(formatters)
  report.start('Formatters')
  for _, name in ipairs(names_in(formatters)) do
    local info = require('conform').get_formatter_info(name)
    if info.error then
      report.error(('%s: %s'):format(name, info.available_msg))
    else
      tool(name, info.command)
    end
  end
end

---@param linters table<string, string[]>
local function check_linters(linters)
  report.start('Linters')
  for _, name in ipairs(names_in(linters)) do
    local linter = require('lint').linters[name]
    if type(linter) == 'function' then linter = linter() end
    local command = linter.cmd
    if type(command) == 'function' then command = command() end
    tool(name, command)
  end
end

---@param ... table<string, string[]>
local function check_parsers(...)
  report.start('Syntax tree parsers')
  require('devastion.plugins.treesitter').load()
  local languages = {} ---@type table<string, true>
  for _, by_filetype in ipairs({ ... }) do
    for filetype in pairs(by_filetype) do
      local language = vim.treesitter.language.get_lang(filetype)
      languages[language or filetype] = true
    end
  end
  for language in vim.spairs(languages) do
    if vim.treesitter.language.add(language) then
      report.ok(language)
    else
      report.warn(language .. ': no parser')
    end
  end
end

---@param path string
---@return 'trusted'|'denied'|'changed'|'unknown'
local function trust(path)
  local real = vim.uv.fs_realpath(path) or path
  local database = vim.fn.stdpath('state') .. '/trust'
  if not vim.uv.fs_stat(database) then return 'unknown' end
  for _, line in ipairs(vim.fn.readfile(database)) do
    local mark, trusted = line:match('^(%S+) (.+)$')
    if trusted == real then
      if mark == '!' then return 'denied' end
      local same = mark == vim.fn.sha256(vim.fn.readblob(real))
      return same and 'trusted' or 'changed'
    end
  end
  return 'unknown'
end

local function check_project()
  report.start('Project')
  local folder = vim.fn.getcwd()
  report.info('Root: ' .. (project.root(folder) or 'none'))
  local files = vim.fs.find({ '.nvim.lua', '.nvimrc', '.exrc' }, {
    path = folder,
    upward = true,
    limit = math.huge,
  })
  if #files == 0 then report.info('No project config') end
  for _, file in ipairs(files) do
    local state = trust(file)
    if state == 'trusted' then
      report.ok(file .. ' is trusted')
    else
      report.warn(
        ('%s is not loaded (%s)'):format(file, state),
        'Read the file, then run :trust in it'
      )
    end
  end
end

function health.check()
  local conform = require('devastion.plugins.conform')
  local lint = require('devastion.plugins.lint')
  conform.load()
  lint.load()

  report.start('Startup')
  report.info(('Config loaded in %.1f ms'):format(vim.g.config_load_ms))
  check_servers()
  check_formatters(conform.formatters)
  check_linters(lint.linters)
  check_parsers(conform.formatters, lint.linters)
  check_project()
end

return health
