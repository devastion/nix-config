local lazy = require('devastion.utils.lazy')
local secret = require('devastion.utils.secret')
local util = require('devastion.utils')

local hidden = { content = { 'Secret file, no preview' } }

---@param glob string
---@return string[]
local function expand(glob)
  local head, choices, tail = glob:match('^(.-){(.-)}(.*)$')
  if not head then return { glob } end
  local globs = {} ---@type string[]
  for _, choice in ipairs(vim.split(choices, ',')) do
    vim.list_extend(globs, expand(head .. choice .. tail))
  end
  return globs
end

---@param format string
---@param globs string[]
---@return string
local function flags(format, globs)
  return vim
    .iter(globs)
    :map(function(glob)
      return vim.fn.shellescape(format:format(glob))
    end)
    :join(' ')
end

---@return boolean
local function guard_previews()
  local expect = util.expect
  local file = require('fzf-lua.previewer.builtin').buffer_or_file
  local diff = require('fzf-lua.previewer.fzf').git_diff
  local entry_to_file = require('fzf-lua.path').entry_to_file
  if
    not (
      expect('fzf-lua buffer_or_file', file, 'table')
      and expect('fzf-lua buffer_or_file.new', file.new, 'function')
      and expect(
        'fzf-lua buffer_or_file.parse_entry',
        file.parse_entry,
        'function'
      )
      and expect('fzf-lua git_diff', diff, 'table')
      and expect('fzf-lua git_diff.cmdline', diff.cmdline, 'function')
      and expect('fzf-lua path.entry_to_file', entry_to_file, 'function')
    )
  then
    return false
  end

  local new = file.new
  function file.new(previewer, ...)
    new(previewer, ...)
    local parse = previewer.parse_entry
    function previewer:parse_entry(...)
      local entry = parse(self, ...)
      if
        entry
        and (
          entry.bufnr and secret.is_secret(entry.bufnr)
          or entry.path and secret.matches(entry.path)
        )
      then
        return hidden
      end
      return entry
    end
    return previewer
  end

  local cmdline = diff.cmdline
  local hide = 'echo ' .. vim.fn.shellescape(hidden.content[1])
  function diff:cmdline(...)
    local preview = cmdline(self, ...)
    local run = type(preview) == 'table' and preview.fn
    if not expect('fzf-lua git_diff:cmdline().fn', run, 'function') then
      return {
        fn = function()
          return hide
        end,
        type = 'cmd',
        field_index = '{} {q}',
      }
    end
    function preview.fn(items, ...)
      local name = (items[1] or ''):gsub('^.* %-> ', '')
      local path = entry_to_file(name, self.opts).path
      if path and secret.matches(path) then return hide end
      return run(items, ...)
    end
    return preview
  end
  return true
end

---@param selected string[]
---@param opts table
local function copy_paths(selected, opts)
  local entry_to_file = require('fzf-lua.path').entry_to_file
  local places = {} ---@type string[]
  for _, item in ipairs(selected) do
    local entry = entry_to_file(item, opts)
    if entry.path then
      local path = vim.fn.fnamemodify(entry.path, ':.')
      local line = entry.line or 0
      places[#places + 1] = line > 0 and ('%s:%d'):format(path, line) or path
    end
  end
  if #places == 0 then return end
  vim.fn.setreg('+', table.concat(places, '\n'))
  vim.notify('Copied ' .. table.concat(places, ', '))
end

local load = lazy.load({ 'mini.nvim', 'fzf-lua' }, function()
  local fzf = require('fzf-lua')
  local actions = require('fzf-lua.actions')
  local defaults = require('fzf-lua.defaults').defaults
  local excluded = vim.iter(secret.globs):map(expand):flatten():totable()
  local public = flags(':(exclude,top,glob,icase)**/%s', excluded)
  local show = { preview = 'git show --color {1} -- ' .. public }
  local private = flags('--iglob=!%s', secret.globs)
  local files = {
    fd_opts = defaults.files.fd_opts .. ' ' .. flags(
      '--exclude=%s',
      vim.tbl_map(function(glob)
        return (
          glob:gsub('%a', function(letter)
            return ('[%s%s]'):format(letter:lower(), letter:upper())
          end)
        )
      end, secret.globs)
    ),
  }
  local images = {} ---@type table<string, string[]>
  for _, extension in ipairs({ 'avif', 'gif', 'jpeg', 'jpg', 'png', 'webp' }) do
    images[extension] =
      { 'chafa', '--animate=off', '--format=symbols', '--probe=off', '--' }
  end
  local previewer = nil
  if not guard_previews() then previewer = false end

  fzf.setup({
    'hide',
    keymap = {
      builtin = {
        true,
        ['<F1>'] = 'toggle-preview',
        ['<F2>'] = 'toggle-preview-wrap',
        ['<F3>'] = 'toggle-fullscreen',
        ['<F4>'] = 'toggle-help',
        ['<C-f>'] = 'preview-half-page-down',
        ['<C-b>'] = 'preview-half-page-up',
        ['<M-j>'] = 'preview-down',
        ['<M-k>'] = 'preview-up',
      },
      fzf = {
        true,
        ['f4'] = false,
        ['?'] = 'put',
        ['ctrl-f'] = 'preview-half-page-down',
        ['ctrl-b'] = 'preview-half-page-up',
        ['alt-j'] = 'preview-down',
        ['alt-k'] = 'preview-up',
        ['ctrl-d'] = 'half-page-down',
        ['ctrl-u'] = 'half-page-up',
        ['ctrl-l'] = 'clear-query',
        ['ctrl-o'] = 'jump',
        ['ctrl-x'] = 'ignore',
        ['ctrl-y'] = 'execute-silent:nvim --server "$FZF_LUA_SERVER"'
          .. [[ --remote-expr "setreg('+', readfile({+f}))"]],
        ['tab'] = 'toggle+down',
      },
    },
    actions = {
      files = {
        true,
        ['ctrl-y'] = { fn = copy_paths, desc = 'copy-path', exec_silent = true },
        ['ctrl-q'] = {
          fn = actions.file_sel_to_qf,
          desc = 'all-to-quickfix',
          prefix = 'select-all',
          postfix = 'deselect-all',
        },
      },
    },
    fzf_colors = true,
    winopts = {
      preview = { horizontal = 'right:50%', vertical = 'up:50%', wrap = true },
    },
    defaults = {
      file_icons = 'mini',
      formatter = 'path.dirname_first',
      previewer = previewer,
    },
    previewers = { builtin = { extensions = images } },
    files = files,
    global = files,
    grep = {
      RIPGREP_CONFIG_PATH = vim.env.RIPGREP_CONFIG_PATH,
      rg_opts = private .. ' --hyperlink-format=none ' .. defaults.grep.rg_opts,
      private = private,
      rg_glob_fn = function(query, opts)
        local search, globs = query:match('(.*)%s%-%-(.*)')
        local typed = vim.iter(globs:gmatch('%S+')):map(vim.fn.shellescape)
        return search,
          '--iglob=' .. typed:join(' --iglob=') .. ' ' .. opts.private
      end,
    },
    lines = {
      filter = function(buf)
        return not secret.is_secret(buf)
      end,
    },
    oldfiles = { cwd_only = true, include_current_session = true },
    marks = { marks = '%a' },
    btags = { ctags_args = '--totals=no -f -' },
    git = {
      files = {
        cmd = 'git ls-files --others --cached --exclude-standard -- ' .. public,
      },
      commits = show,
      reflog = show,
      stash = { preview = 'git diff --color {1}^ {1} -- ' .. public },
      diff = {
        preview = 'git diff --color=always {ref1} {ref} -- {file} ' .. public,
      },
      hunks = { cmd = defaults.git.hunks.cmd .. ' -- ' .. public },
    },
  })
  fzf.register_ui_select(function(opts)
    local title = vim.trim(opts.prompt or 'Select'):gsub('[:>]$', '')
    return { prompt = '> ', winopts = { title = (' %s '):format(title) } }
  end)
end)

lazy.ui('select', load)

---@return { cwd: string }
local function here()
  return { cwd = vim.fn.expand('%:p:h') }
end

---@param picker string
---@param opts? table
local function pick(picker, opts)
  load()
  local folder = opts and opts.cwd or vim.fn.getcwd()
  if picker:find('grep') and secret.matches(folder .. '/file') then
    util.warn('This folder holds secrets')
    return
  end
  require('fzf-lua')[picker](opts)
end

local warnings = { severity_limit = vim.diagnostic.severity.WARN }

local keys = {
  { '<leader>:', 'command_history', 'Command history' },
  { '<leader>U', 'undotree', 'Undo tree' },
  { '<leader><Space>', 'global', 'Global finder' },
  { '<leader>/', 'live_grep', 'Live grep' },
  { '<leader>,', 'buffers', 'Buffers' },
  { '<F1>', 'helptags', 'Help tags' },
  { '<leader>bb', 'buffers', 'Buffers' },
  { '<leader>xx', 'diagnostics_workspace', 'Workspace diagnostics' },
  { '<leader>xX', 'diagnostics_document', 'Buffer diagnostics' },

  { '<leader>ff', 'files', 'Files (cwd)' },
  { '<leader>fF', 'files', 'Files (buffer dir)', here },
  { '<leader>fg', 'git_files', 'Git files (cwd)' },
  { '<leader>fG', 'git_files', 'Git files (buffer dir)', here },
  { '<leader>fb', 'buffers', 'Buffers' },
  { '<leader>fB', 'buffers', 'Buffers (buffer dir)', here },
  { '<leader>fr', 'oldfiles', 'Recent files' },
  { '<leader>fH', 'history', 'Recent files (everywhere)' },
  { '<leader>ft', 'filetypes', 'File types' },
  { '<leader>f<Tab>', 'tabs', 'Tabs' },
  { '<leader>fa', 'args', 'Argument list' },
  { '<leader>fp', 'profiles', 'Fzf profiles' },
  { '<leader>fc', 'colorschemes', 'Colorschemes' },
  { '<leader>fC', 'awesome_colorschemes', 'Colorschemes to download' },
  { '<leader>fh', 'search_history', 'Search history' },

  { '<leader>sg', 'live_grep', 'Live grep' },
  { '<leader>sg', 'grep_visual', 'Grep selection', nil, 'x' },
  { '<leader>sG', 'live_grep', 'Live grep (buffer dir)', here },
  { '<leader>sb', 'lgrep_curbuf', 'Grep buffer' },
  { '<leader>sw', 'grep_cword', 'Grep word' },
  { '<leader>sw', 'grep_visual', 'Grep selection', nil, 'x' },
  { '<leader>sW', 'grep_cWORD', 'Grep WORD' },
  { '<leader>sR', 'grep', 'Repeat grep', { resume = true } },
  { '<leader>sr', 'resume', 'Resume' },
  { '<leader>s/', 'blines', 'Buffer lines' },
  { '<leader>s?', 'lines', 'Open buffer lines' },
  { '<leader>sd', 'diagnostics_workspace', 'Diagnostics (all)', warnings },
  { '<leader>sD', 'diagnostics_document', 'Diagnostics (buffer)', warnings },
  { '<leader>ss', 'treesitter', 'Treesitter symbols' },
  { '<leader>sS', 'lsp_document_symbols', 'Document symbols' },
  { '<leader>sy', 'lsp_workspace_symbols', 'Workspace symbols' },
  { '<leader>sY', 'lsp_live_workspace_symbols', 'Live workspace symbols' },
  { '<leader>sf', 'lsp_finder', 'LSP finder' },
  { "<leader>'", 'marks', 'Marks' },
  { '<leader>"', 'registers', 'Registers' },
  { "<leader>s'", 'marks', 'Marks' },
  { '<leader>s"', 'registers', 'Registers' },
  { '<leader>sj', 'jumps', 'Jumps' },
  { '<leader>sC', 'changes', 'Changes' },
  { '<leader>sl', 'loclist', 'Location list' },
  { '<leader>sL', 'loclist_stack', 'Location list stack' },
  { '<leader>sq', 'quickfix', 'Quickfix list' },
  { '<leader>sQ', 'quickfix_stack', 'Quickfix stack' },
  { '<leader>s;', 'grep_quickfix', 'Grep quickfix' },
  { '<leader>s,', 'lgrep_quickfix', 'Live grep quickfix' },
  { '<leader>st', 'tagstack', 'Tag stack' },
  { '<leader>sT', 'tags', 'Tag list' },
  { '<leader>sF', 'btags', 'Buffer tags' },
  { '<leader>sa', 'autocmds', 'Autocommands' },
  { '<leader>sB', 'builtin', 'Picker list' },
  { '<leader>sc', 'commands', 'Commands' },
  { '<leader>sh', 'helptags', 'Help tags' },
  { '<leader>sH', 'highlights', 'Highlights' },
  { '<leader>sk', 'keymaps', 'Keymaps' },
  { '<leader>sM', 'manpages', 'Man pages' },
  { '<leader>so', 'nvim_options', 'Neovim options' },
  { '<leader>sv', 'serverlist', 'Neovim servers' },
  { '<leader>sz', 'zoxide', 'Zoxide' },
  { '<leader>s=', 'spell_suggest', 'Spell suggest' },
  { '<leader>s!', 'spellcheck', 'Spellcheck' },
  { '<leader>sm', 'tmux_buffers', 'Tmux buffers' },

  { '<leader>gs', 'git_status', 'Status' },
  { '<leader>gS', 'git_stash', 'Stash' },
  { '<leader>gl', 'git_bcommits', 'Log (buffer)' },
  { '<leader>gL', 'git_commits', 'Log (repo)' },
  { '<leader>gB', 'git_blame', 'Blame (buffer)' },
  { '<leader>gD', 'git_diff', 'Diff (repo)' },
  { '<leader>gH', 'git_hunks', 'Hunks (repo)' },
  { '<leader>gc', 'git_branches', 'Branches' },
  { '<leader>gt', 'git_tags', 'Tags' },
  { '<leader>gw', 'git_worktrees', 'Worktrees' },
  { '<leader>gF', 'git_reflog', 'Reflog' },
}

for _, key in ipairs(keys) do
  local lhs, picker, desc, opts, mode = unpack(key, 1, 5)
  util.map(mode or 'n', lhs, function()
    pick(picker, type(opts) == 'function' and opts() or opts)
  end, desc)
end

return { load = load, pick = pick }
