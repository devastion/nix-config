local lazy = require('devastion.utils.lazy')
local secret = require('devastion.utils.secret')
local toggle = require('devastion.utils.toggle')
local util = require('devastion.utils')

---@class devastion.LinterRule
---@field config? string[]
---@field applies? fun(path: string): boolean
---@field setup? fun(linter: table)

local linters = {
  dockerfile = { 'hadolint' },
  lua = { 'selene' },
  make = { 'checkmake' },
  markdown = { 'markdownlint-cli2' },
  mysql = { 'sqlfluff' },
  nix = { 'statix', 'deadnix' },
  sql = { 'sqlfluff' },
  yaml = { 'actionlint', 'yamllint' },
  zsh = { 'zsh' },
}

---@type table<string, devastion.LinterRule>
local rules = {
  actionlint = {
    applies = function(path)
      return path:find('/%.github/workflows/[^/]+$') ~= nil
    end,
  },
  deadnix = {
    setup = function(linter)
      local parser = linter.parser
      linter.parser = function(output, buf, cwd)
        return output:find('"line"', 1, true) and parser(output, buf, cwd) or {}
      end
    end,
  },
  ['markdownlint-cli2'] = {
    config = {
      '.markdownlint-cli2.jsonc',
      '.markdownlint-cli2.yaml',
      '.markdownlint.jsonc',
      '.markdownlint.json',
      '.markdownlint.yaml',
      '.markdownlint.yml',
    },
  },
  selene = { config = { 'selene.toml' } },
  sqlfluff = { config = { '.sqlfluff' } },
  zsh = {
    setup = function(linter)
      linter.stdin = false
      linter.args = { '--no-exec', '--no-rcs', '--no-globalrcs' }
    end,
  },
}

local load = lazy.load({ 'nvim-lint' }, function()
  local lint = require('lint')
  for filetype, names in pairs(linters) do
    lint.linters_by_ft[filetype] =
      vim.list_extend(lint.linters_by_ft[filetype] or {}, names)
  end
  for name, rule in pairs(rules) do
    if rule.setup then rule.setup(lint.linters[name]) end
  end
end)

---@param buf? integer
local function clear(buf)
  load()
  local lint = require('lint')
  for _, names in pairs(lint.linters_by_ft) do
    for _, name in ipairs(names) do
      vim.diagnostic.reset(lint.get_namespace(name), buf)
    end
  end
end

---@param buf integer
local function run(buf)
  local automatic = vim.b[buf].autolint
  if automatic == nil then automatic = vim.g.autolint end
  if automatic == false then return clear(buf) end
  local path = vim.api.nvim_buf_get_name(buf)
  if
    vim.bo[buf].buftype ~= ''
    or vim.bo[buf].filetype == 'bigfile'
    or secret.is_secret(buf)
    or not vim.uv.fs_stat(path)
  then
    return
  end
  load()
  vim.api.nvim_buf_call(buf, function()
    require('lint').try_lint(nil, {
      filter = function(linter)
        local command = linter.cmd
        if type(command) == 'function' then command = command() end
        if vim.fn.executable(command) ~= 1 then return false end
        local rule = rules[linter.name] or {}
        if rule.applies and not rule.applies(path) then return false end
        return not rule.config or vim.fs.root(buf, rule.config) ~= nil
      end,
      wrap_linter = function(linter)
        local rule = rules[linter.name] or {}
        linter.cwd = vim.fs.root(buf, rule.config or '.git')
        return linter
      end,
    })
  end)
end

vim.api.nvim_create_autocmd({ 'FileType', 'BufWritePost' }, {
  group = util.group('lint'),
  desc = 'Lint on open and on save',
  callback = function(ev)
    if vim.v.vim_did_enter == 1 then return run(ev.buf) end
    lazy.later(function()
      run(ev.buf)
    end)
  end,
})

vim.api.nvim_create_user_command('Lint', function(args)
  if args.bang then
    clear()
  else
    run(vim.api.nvim_get_current_buf())
  end
end, { bang = true, desc = 'Lint the buffer, or clear all results with !' })

util.map('n', '<leader>cl', '<Cmd>Lint<CR>', 'Lint')
for key, item in pairs({
  l = { 'lint', 'g' },
  L = { 'lint (buffer)', 'b' },
}) do
  local name, scope = item[1], item[2]
  local flip = toggle.flag(scope, 'autolint')
  toggle.map(key, name, function()
    local on = flip()
    vim.cmd.Lint({ bang = scope == 'g' and not on })
    return on
  end)
end

return { load = load, linters = linters }
