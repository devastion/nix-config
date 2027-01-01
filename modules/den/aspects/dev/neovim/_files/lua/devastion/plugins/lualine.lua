local lazy = require('devastion.utils.lazy')
local util = require('devastion.utils')

local separator = '  '
local prose = { 'asciidoc', 'markdown', 'mdx', 'pandoc', 'tex', 'text' }
local without_winbar = {
  'DiffviewFileHistory',
  'DiffviewFiles',
  'agent',
  'checkhealth',
  'dap-repl',
  'dap-view',
  'dap-view-term',
  'gitcommit',
  'grug-far',
  'help',
  'man',
  'qf',
}

---@param group string
---@return { fg: string? }
local function foreground(group)
  local color = vim.api.nvim_get_hl(0, { name = group, link = false }).fg
  return { fg = color and ('#%06x'):format(color) }
end

---@return { fg: string? }
local function muted()
  return foreground('Comment')
end

---@return string?
local function file_group()
  local file = vim.b.file
  return file and (vim.bo.modified and 'DiagnosticWarn' or file.group)
end

---@return string
local function words()
  local count = vim.fn.wordcount()
  local number = count.visual_words or count.words
  return ('%d %s (%d min)'):format(
    number,
    number == 1 and 'word' or 'words',
    math.ceil(number / 200)
  )
end

---@return string
local function formatters()
  local conform = package.loaded.conform
  if not conform or vim.b.secret then return '' end
  return table.concat(conform.list_formatters_for_buffer(), separator)
end

---@return string
local function linters()
  local lint = package.loaded.lint
  if not lint or vim.b.secret then return '' end
  local names = {} ---@type string[]
  for _, filetype in ipairs(vim.split(vim.bo.filetype, '.', { plain = true })) do
    vim.list_extend(names, lint.linters_by_ft[filetype] or {})
  end
  return table.concat(names, separator)
end

---@return string
local function servers()
  local names = vim.tbl_map(function(client)
    return client.name
  end, vim.lsp.get_clients({ bufnr = 0 }))
  return table.concat(names, separator)
end

---@return string
local function agents()
  local agent = package.loaded.agent
  if not agent then return '' end
  local status = agent.status()
  if status.total == 0 then return '' end
  local parts = { ('󰚩 %d'):format(status.total) }
  if status.working > 0 then
    parts[#parts + 1] = status.working .. ' working'
  end
  if status.unread > 0 then parts[#parts + 1] = status.unread .. ' unread' end
  return table.concat(parts, ' · ')
end

---@return { fg: string? }?
local function agents_color()
  local agent = package.loaded.agent
  if agent and agent.status().unread > 0 then
    return foreground('DiagnosticWarn')
  end
end

vim.api.nvim_create_autocmd(
  { 'BufEnter', 'BufWritePost', 'FileChangedShellPost', 'FocusGained' },
  {
    group = util.group('permissions'),
    desc = 'Read file permissions for the status line',
    callback = function(ev)
      local name = vim.api.nvim_buf_get_name(ev.buf)
      local text = vim.bo[ev.buf].buftype == '' and vim.fn.getfperm(name) or ''
      vim.b[ev.buf].file = text ~= ''
          and {
            permissions = text,
            group = vim.fn.executable(name) == 1 and 'DiagnosticError'
              or vim.fn.filewritable(name) == 0 and 'Comment'
              or nil,
          }
        or nil
    end,
  }
)

vim.o.statusline = ' '
vim.api.nvim_create_autocmd('VimEnter', {
  group = util.group('winbar'),
  desc = 'Keep a line free for the window bar',
  callback = function()
    if not vim.list_contains(without_winbar, vim.bo.filetype) then
      vim.o.winbar = ' '
    end
  end,
})

lazy.later(lazy.load({ 'lualine.nvim' }, function()
  require('devastion.plugins.mini.icons')()
  local signs = vim.diagnostic.config().signs.text
  local winbar = {
    lualine_c = {
      {
        'filetype',
        icon_only = true,
        padding = { left = 1, right = 0 },
      },
      {
        'filename',
        path = 4,
        symbols = {
          modified = '',
          readonly = '󰌾',
          unnamed = '',
        },
        color = function()
          local group = file_group()
          return group and foreground(group)
        end,
      },
      {
        words,
        cond = function()
          return vim.list_contains(prose, vim.bo.filetype)
        end,
      },
      'selectioncount',
    },
    lualine_x = {
      { formatters, color = muted },
      { linters, color = muted },
      servers,
    },
  }
  local lualine = require('lualine')
  lualine.setup({
    options = {
      component_separators = '',
      section_separators = '',
      disabled_filetypes = { winbar = without_winbar },
    },
    sections = {
      lualine_b = { { 'branch', icon = '' } },
      lualine_c = {
        {
          'diagnostics',
          symbols = {
            error = signs[1] .. ' ',
            warn = signs[2] .. ' ',
            info = signs[3] .. ' ',
            hint = signs[4] .. ' ',
          },
        },
      },
      lualine_x = {
        { agents, color = agents_color },
        {
          'diff',
          symbols = {
            added = '󰐕 ',
            modified = '∼ ',
            removed = '󰍴 ',
          },
          source = function()
            local count = vim.b.gitsigns_status_dict
            return count
              and {
                added = count.added,
                modified = count.changed,
                removed = count.removed,
              }
          end,
        },
        {
          function()
            return vim.b.file and vim.b.file.permissions or ''
          end,
          color = function()
            return foreground(file_group() or 'DiagnosticOk')
          end,
        },
        'encoding',
        {
          'fileformat',
          symbols = { unix = 'LF', dos = 'CRLF', mac = 'CR' },
        },
        'filetype',
      },
    },
    winbar = winbar,
    inactive_winbar = winbar,
  })
  lualine.refresh({ force = true })
  vim.o.winbar = ''
end))
