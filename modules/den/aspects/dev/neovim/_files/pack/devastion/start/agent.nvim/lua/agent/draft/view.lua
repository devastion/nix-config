local M = {}

local config = require('agent.config')
local float = require('agent.float')

local ITEM_ROW = 4
local HINTS = ' p paste · a note · e edit · r recapture · d remove · t target'
  .. ' · ? keys · q close '
local namespace = vim.api.nvim_create_namespace('agent.draft.view')

---@param buf integer
---@param first? integer
---@param last integer
local function highlight_markdown(buf, first, last)
  if not first then return vim.treesitter.stop(buf) end
  local ok, parser =
    pcall(vim.treesitter.get_parser, buf, 'markdown', { error = false })
  if not ok or not parser then return end
  parser:set_included_regions({ { { first, 0, last, 0 } } })
  if not vim.treesitter.highlighter.active[buf] then
    vim.treesitter.start(buf, 'markdown')
  end
end

---@class agent.DraftKey
---@field [1] string
---@field [2] fun(row: integer)
---@field [3] string
---@field item? boolean

---@param host agent.DraftHost
---@param model table
---@return table
function M.new(host, model)
  local V = {}
  local win, buf, revealed, return_win, origin_project
  local selected, help = 1, false

  local function visible()
    return win
      and vim.api.nvim_win_is_valid(win)
      and vim.api.nvim_win_get_buf(win) == buf
  end

  local function at_item()
    local row = vim.api.nvim_win_get_cursor(win)[1] - ITEM_ROW + 1
    if model.items()[row] then return row end
  end

  function V.current()
    return visible() and at_item() or selected
  end

  function V.origin()
    return visible()
      and vim.api.nvim_get_current_win() == win
      and origin_project
  end

  function V.select(index)
    local count = #model.items()
    selected = math.max(1, math.min(index, count))
    if visible() and count > 0 then
      vim.api.nvim_win_set_cursor(win, { ITEM_ROW + selected - 1, 0 })
    end
  end

  function V.refresh()
    if not visible() then return end
    local items, target = model.items(), model.target()
    local cursor = vim.api.nvim_win_get_cursor(win)
    local lines = {
      ('%s · %d item%s'):format(
        host.describe(target),
        #items,
        #items == 1 and '' or 's'
      ),
      '',
      '',
    }
    local preview, stale, redacted, aliases_now =
      {}, false, false, model.aliases()
    local marks = {} ---@type { [1]: integer, [2]: integer, [3]: string }[]
    local available = target ~= nil and host.available(target)
    marks[1] = { 0, 0, available and 'Title' or 'DiagnosticWarn' }
    for i, item in ipairs(items) do
      local reason, secret, unknown = model.status(item, aliases_now)
      local hidden = unknown
      for source in pairs(secret) do
        if reason or not revealed or not revealed[source] then hidden = true end
      end
      local title = hidden
          and (item.kind .. (unknown and ' [unavailable]' or ' [secret]'))
        or vim.fn.strtrans(item.title)
      local label = ('%2d  %s'):format(i, title)
      lines[#lines + 1] = label
        .. (reason and (' [stale: ' .. reason .. ']') or '')
      if hidden then marks[#marks + 1] = { #lines - 1, 4, 'DiagnosticInfo' } end
      if reason then
        marks[#marks + 1] = { #lines - 1, #label, 'DiagnosticWarn' }
      end
      if reason then
        stale = true
      elseif hidden then
        redacted = true
        preview[i] = '[secret item hidden]'
      else
        preview[i] = model.part(item)
      end
    end
    local actions = {}
    if #items == 0 then
      actions[1] = 'Stage context from a source window'
    else
      if not available then
        actions[#actions + 1] = 't choose a running target'
      end
      if stale then
        actions[#actions + 1] = 'r recapture or d remove stale items'
      end
      if #actions == 0 then
        actions[1] = 'p paste / P paste without focusing the agent'
      end
    end
    lines[2] = (float.bordered() and '' or '? keys · ')
      .. table.concat(actions, ' · ')
    marks[#marks + 1] = {
      1,
      0,
      #items > 0 and (stale or not available) and 'DiagnosticWarn' or 'Comment',
    }
    lines[#lines + 1] = ''
    if help then
      local first = #lines
      vim.list_extend(lines, {
        'p Paste  P Paste without focusing the agent',
        'a Add note  e Edit note  r Recapture stale item',
        'd Remove item  J/K Move item',
        't Choose destination  v Reveal/hide secret text',
        '? Toggle keys  q Close review',
        '',
      })
      for row = first, #lines - 1 do
        marks[#marks + 1] = { row, 0, 'Comment' }
      end
    end
    local markdown ---@type integer?
    marks[#marks + 1] = {
      #lines,
      0,
      #items == 0 and 'Comment' or stale and 'DiagnosticWarn' or 'Title',
    }
    if #items == 0 then
      lines[#lines + 1] =
        'Empty. Press a to add a note, or stage context from the source window.'
    elseif stale then
      lines[#lines + 1] =
        'Recapture with r. If the original source or range was lost, remove the item and stage it again.'
    else
      lines[#lines + 1] = redacted and 'Preview (secret items hidden)'
        or 'Preview (text pasted into the agent)'
      lines[#lines + 1] = ''
      markdown = #lines
      vim.list_extend(
        lines,
        vim.split(table.concat(preview, '\n\n'), '\n', { plain = true })
      )
    end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
    for _, mark in ipairs(marks) do
      vim.api.nvim_buf_set_extmark(buf, namespace, mark[1], mark[2], {
        end_col = #lines[mark[1] + 1],
        hl_group = mark[3],
      })
    end
    highlight_markdown(buf, markdown, #lines)
    local row = math.min(cursor[1], #lines)
    vim.api.nvim_win_set_cursor(win, { row, math.min(cursor[2], #lines[row]) })
  end

  function V.changed()
    revealed = nil
    V.refresh()
  end

  function V.close()
    if visible() then
      local restore = vim.api.nvim_get_current_win() == win and return_win
      vim.api.nvim_win_close(win, true)
      if restore and vim.api.nvim_win_is_valid(restore) then
        vim.api.nvim_set_current_win(restore)
      end
    end
    win, buf, revealed, return_win = nil, nil, nil, nil
  end

  function V.reset()
    V.close()
    selected, help = 1, false
  end

  local function reveal()
    if revealed then
      revealed = nil
      V.refresh()
      return
    end
    local allowed, aliases_now = {}, model.aliases()
    for _, item in ipairs(model.items()) do
      local reason, sources = model.status(item, aliases_now)
      if not reason then
        for source in pairs(sources) do
          allowed[source] = true
        end
      end
    end
    if next(allowed) == nil then return end
    local expected, window = model.revision(), win
    vim.ui.select(
      { 'Cancel', 'Reveal locally' },
      { prompt = 'Show secret text in this preview?' },
      function(choice)
        if
          choice == 'Reveal locally'
          and model.revision() == expected
          and visible()
          and win == window
        then
          revealed = allowed
          config.options.on_reveal(buf)
          V.refresh()
        end
      end
    )
  end

  ---@param keys agent.DraftKey[]
  ---@return true
  function V.open(keys)
    if vim.api.nvim_get_current_win() ~= win then
      origin_project = host.project and host.project()
      config.options.on_open('draft', V.close)
      return_win = vim.api.nvim_get_current_win()
    end
    local here = visible()
      and vim.api.nvim_win_get_tabpage(win)
        == vim.api.nvim_get_current_tabpage()
    if visible() and not here then V.close() end
    if here then
      vim.api.nvim_set_current_win(win)
      V.refresh()
      return true
    end
    local function geometry()
      return float.geometry(function(columns, rows)
        return math.min(100, columns - 4), math.min(30, rows - 3)
      end)
    end
    buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = 'wipe'
    vim.bo[buf].undolevels = -1
    vim.bo[buf].undofile = false
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = 'agent'
    revealed = nil
    local bordered = float.bordered()
    local layout = vim.tbl_extend('error', geometry(), {
      style = 'minimal',
      title = bordered and ' Context draft ' or nil,
      footer = bordered and HINTS or nil,
    })
    win = vim.api.nvim_open_win(buf, true, layout)
    vim.wo[win].wrap = true
    float.watch(win, geometry, V.refresh)
    vim.api.nvim_create_autocmd({ 'CursorMoved', 'WinLeave' }, {
      buf = buf,
      callback = function()
        if visible() then selected = at_item() or selected end
      end,
    })
    vim.api.nvim_create_autocmd({ 'WinEnter', 'CursorHold' }, {
      buf = buf,
      callback = V.refresh,
    })
    local function map(key, fn, desc)
      vim.keymap.set('n', key, fn, { desc = desc, silent = true, buf = buf })
    end
    map('q', function()
      selected = at_item() or selected
      V.close()
    end, 'Close draft review')
    map('?', function()
      help = not help
      V.refresh()
    end, 'Toggle draft keys')
    map('v', reveal, 'Reveal or hide secret preview')
    for _, key in ipairs(keys) do
      map(key[1], function()
        if key.item and not at_item() then return end
        key[2](vim.api.nvim_win_get_cursor(win)[1] - ITEM_ROW + 1)
      end, key[3])
    end
    V.refresh()
    V.select(selected)
    return true
  end

  return V
end

return M
