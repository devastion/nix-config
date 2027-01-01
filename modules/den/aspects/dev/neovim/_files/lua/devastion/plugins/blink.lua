local lazy = require('devastion.utils.lazy')

---@param ctx blink.cmp.DrawItemContext
---@return string, string
local function icon(ctx)
  local icons = require('mini.icons')
  if ctx.source_id == 'path' then
    local entry = ctx.item.data
    local category = entry.type == 'directory' and 'directory' or 'file'
    return icons.get(category, entry.full_path)
  end
  return icons.get('lsp', ctx.kind)
end

---@param ctx blink.cmp.DrawItemContext
---@return string
local function icon_highlight(ctx)
  return (select(2, icon(ctx)))
end

---@param cmp blink.cmp.API
---@return boolean?
local function cancel_selection(cmp)
  return cmp.get_selected_item() and cmp.cancel()
end

---@param cmp blink.cmp.API
---@return boolean?
local function show_after_word(cmp)
  local col = vim.fn.col('.') - 1
  return vim.api.nvim_get_current_line():sub(col, col):find('%S') and cmp.show()
end

---@return integer[]
local function open_buffers()
  return vim.tbl_filter(function(buf)
    return vim.bo[buf].buftype ~= 'nofile' and not vim.b[buf].secret
  end, vim.tbl_map(vim.api.nvim_win_get_buf, vim.api.nvim_list_wins()))
end

local load = lazy.load(
  { 'mini.nvim', 'friendly-snippets', 'blink.cmp' },
  function()
    local selection = { preselect = false }
    require('blink.cmp').setup({
      enabled = function()
        return not vim.b.secret and vim.bo.filetype ~= 'bigfile'
      end,
      keymap = {
        preset = 'none',
        ['<C-f>'] = { 'scroll_documentation_down', 'fallback' },
        ['<C-b>'] = { 'scroll_documentation_up', 'fallback' },
        ['<C-n>'] = { 'select_next', 'show', 'fallback' },
        ['<C-p>'] = { 'select_prev', 'fallback' },
        ['<Down>'] = { 'select_next', 'fallback' },
        ['<Up>'] = { 'select_prev', 'fallback' },
        ['<C-Space>'] = { 'show', 'show_documentation', 'hide_documentation' },
        ['<C-k>'] = { 'show_signature', 'hide_signature', 'fallback' },
        ['<C-e>'] = { 'hide', 'fallback' },
        ['<Esc>'] = { cancel_selection, 'fallback' },
        ['<CR>'] = { 'accept', 'fallback' },
        ['<Tab>'] = {
          'snippet_forward',
          'select_next',
          show_after_word,
          'fallback',
        },
        ['<S-Tab>'] = { 'snippet_backward', 'select_prev', 'fallback' },
      },
      completion = {
        list = { selection = selection },
        documentation = { auto_show = true, auto_show_delay_ms = 0 },
        menu = {
          auto_show = function()
            return not vim.snippet.active()
          end,
          draw = {
            columns = { { 'kind_icon' }, { 'label' }, { 'kind' } },
            components = {
              kind_icon = {
                text = function(ctx)
                  return (icon(ctx))
                end,
                highlight = icon_highlight,
              },
              kind = { highlight = icon_highlight },
            },
          },
        },
      },
      signature = { enabled = true },
      fuzzy = {
        implementation = 'rust',
        sorts = { 'exact', 'score', 'sort_text', 'label' },
        prebuilt_binaries = { download = false },
      },
      cmdline = {
        keymap = {
          preset = 'none',
          ['<CR>'] = { 'accept_and_enter', 'fallback' },
          ['<Tab>'] = { 'show_and_insert', 'select_next' },
          ['<S-Tab>'] = { 'select_prev' },
          ['<C-Space>'] = { 'show', 'fallback' },
          ['<C-n>'] = { 'select_next', 'fallback' },
          ['<C-p>'] = { 'select_prev', 'fallback' },
        },
        completion = {
          menu = { auto_show = true },
          list = { selection = selection },
        },
        sources = function()
          return vim.b.secret and { 'cmdline' } or { 'buffer', 'cmdline' }
        end,
      },
      sources = {
        default = { 'lsp', 'buffer', 'snippets', 'path' },
        providers = {
          buffer = { opts = { get_bufnrs = open_buffers } },
          snippets = {
            opts = {
              extended_filetypes = { ['yaml.docker-compose'] = { 'yaml' } },
            },
          },
        },
      },
    })
  end
)

lazy.later(load)

return load
