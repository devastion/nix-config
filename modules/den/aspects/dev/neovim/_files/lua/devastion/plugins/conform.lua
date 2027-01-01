local lazy = require('devastion.utils.lazy')
local secret = require('devastion.utils.secret')
local toggle = require('devastion.utils.toggle')
local toolchain = require('devastion.utils.toolchain')
local util = require('devastion.utils')

local script = { 'deno_fmt', 'oxfmt', stop_after_first = true }
local formatters = {
  astro = { 'oxfmt' },
  bash = { 'shfmt' },
  css = { 'oxfmt' },
  go = { 'goimports', 'gofumpt' },
  html = { 'oxfmt' },
  javascript = script,
  javascriptreact = script,
  json = { 'oxfmt' },
  jsonc = { 'oxfmt' },
  less = { 'oxfmt' },
  lua = { 'stylua' },
  markdown = { 'mdformat' },
  mdx = { 'oxfmt' },
  mysql = { 'sqlfluff' },
  nix = { 'nixfmt' },
  php = { 'php_cs_fixer' },
  python = { 'ruff_format' },
  rust = { 'rustfmt' },
  scss = { 'oxfmt' },
  sh = { 'shfmt' },
  sql = { 'sqlfluff' },
  toml = { 'taplo' },
  typescript = script,
  typescriptreact = script,
  yaml = { 'yamlfmt' },
  zsh = { 'shfmt_zsh' },
}

local rules = {
  deno_fmt = {
    condition = function(_, ctx)
      return toolchain.is_deno(ctx.buf)
    end,
  },
  mdformat = { prepend_args = { '--number' } },
  oxfmt = {
    command = function(_, ctx)
      return toolchain.uses_vite_plus(ctx.dirname) and 'vp' or 'oxfmt'
    end,
    prepend_args = function(self, ctx)
      if toolchain.uses_vite_plus(ctx.dirname) then return { 'fmt' } end
      if self:cwd(ctx) then return {} end
      return {
        '--config',
        vim.fs.dirname(vim.fn.stdpath('config')) .. '/oxfmt/oxfmtrc.json',
      }
    end,
  },
  php_cs_fixer = { append_args = { '--no-interaction' } },
  shfmt = {
    append_args = function(_, ctx)
      if vim.fs.root(ctx.dirname, '.editorconfig') then return {} end
      return { '-ci', '-sr' }
    end,
  },
  shfmt_zsh = {
    command = 'shfmt',
    args = { '-ln', 'zsh', '-i', '2', '-filename', '$FILENAME' },
  },
  sqlfluff = {
    cwd = function(self, ctx)
      return require('conform.util').root_file({ '.sqlfluff' })(self, ctx)
    end,
    require_cwd = true,
  },
  stylua = {
    args = { '--respect-ignores', '--stdin-filepath', '$FILENAME', '-' },
    range_args = function(_, ctx)
      local first, last =
        require('conform.util').get_offsets_from_range(ctx.buf, ctx.range)
      return {
        '--stdin-filepath',
        '$FILENAME',
        '--range-start=' .. first,
        '--range-end=' .. last,
        '-',
      }
    end,
  },
}

local load = lazy.load({ 'conform.nvim' }, function()
  require('conform').setup({
    formatters_by_ft = vim.tbl_map(function(names)
      return vim.tbl_extend('error', { lsp_format = 'never' }, names)
    end, formatters),
    default_format_opts = { lsp_format = 'fallback', timeout_ms = 5000 },
    notify_no_formatters = false,
    formatters = rules,
  })
end)

local skipped = {
  '/node_modules/',
  '%.min%.',
  '%.generated%.',
  '%.lock$',
  '/package%-lock%.json$',
}

---@param buf integer
---@return boolean
local function wanted(buf)
  local options, variables = vim.bo[buf], vim.b[buf]
  local automatic = variables.autoformat
  if automatic == nil then automatic = vim.g.autoformat end
  local name = vim.api.nvim_buf_get_name(buf)
  return automatic ~= false
    and not (variables.skip_format or variables.hex)
    and options.buftype == ''
    and options.modifiable
    and not options.readonly
    and options.filetype ~= 'bigfile'
    and not secret.is_secret(buf)
    and not vim.iter(skipped):any(function(pattern)
      return name:find(pattern) ~= nil
    end)
    and not vim
      .iter(vim.api.nvim_buf_get_lines(buf, 0, 5, false))
      :any(function(line)
        return line:find('@generated', 1, true)
          or line:find('DO NOT EDIT', 1, true)
      end)
end

vim.api.nvim_create_autocmd('BufWritePre', {
  group = util.group('format'),
  desc = 'Format on save',
  callback = function(ev)
    if not wanted(ev.buf) then return end
    vim.cmd.Repair()
    load()
    require('conform').format({ bufnr = ev.buf })
  end,
})

vim.api.nvim_create_user_command('Format', function(args)
  if secret.is_secret(0) then
    return util.warn('Secret files are not formatted')
  end
  local range
  if args.range > 0 then
    range = {
      start = { args.line1, 0 },
      ['end'] = { args.line2, #vim.fn.getline(args.line2) },
    }
  end
  load()
  if not require('conform').format({ async = true, range = range }) then
    util.warn('No formatter is set up for this file')
  end
end, { range = true, desc = 'Format the buffer or the range' })

util.map('n', '<leader>cf', '<Cmd>Format<CR>', 'Format buffer')
util.map('x', '<leader>cf', ':Format<CR>', 'Format selection')
toggle.map('f', 'format on save', toggle.flag('g', 'autoformat'))
toggle.map('F', 'format on save (buffer)', toggle.flag('b', 'autoformat'))
vim.api.nvim_create_user_command('FormatToggle', function(args)
  local on = toggle.flag(args.bang and 'b' or 'g', 'autoformat')()
  toggle.report('format on save', on)
end, { bang = true, desc = 'Toggle format on save (! for this buffer)' })

return { load = load, formatters = formatters }
