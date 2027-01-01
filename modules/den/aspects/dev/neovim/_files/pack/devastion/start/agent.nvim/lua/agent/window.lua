local config = require('agent.config')
local float = require('agent.float')

local window = {}

---@class agent.WindowHost
---@field current fun(): agent.Session?
---@field index fun(s: agent.Session): integer?
---@field list agent.Session[]
---@field state fun(s: agent.Session): string
---@field report fun(message: string): false
---@field refresh fun()

---@param host agent.WindowHost
---@return table
function window.new(host)
  local W = {}
  local win, buf, return_win ---@type integer?, integer?, integer?
  local layout ---@type agent.Layout?

  ---@param s agent.Session
  ---@return string
  local function session_name(s)
    local name = vim.fn.strtrans(vim.fs.basename(s.cwd))
    return s.label and (s.label .. ' · ' .. name) or name
  end

  ---@return boolean
  function W.visible()
    return win ~= nil
      and vim.api.nvim_win_is_valid(win)
      and vim.api.nvim_win_get_buf(win) == buf
  end

  ---@return boolean
  function W.here()
    return W.visible()
      and vim.api.nvim_win_get_tabpage(win)
        == vim.api.nvim_get_current_tabpage()
  end

  ---@param s agent.Session
  ---@return boolean
  function W.shows(s)
    return W.here() and buf == s.buf
  end

  ---@return boolean
  function W.focused()
    return W.visible() and vim.api.nvim_get_current_win() == win
  end

  ---@return agent.Layout
  function W.layout()
    return layout or config.options.layout
  end

  ---@param name agent.Layout
  function W.set_layout(name)
    W.hide()
    layout = name
  end

  function W.render()
    local s = host.current()
    if s and W.shows(s) then s.unread = false end
    host.refresh()
    if not W.visible() or not s then return end
    local tabs, total, unread = {}, 0, 0
    local width = vim.api.nvim_win_get_width(win)
    for i, session in ipairs(host.list) do
      local text = (' %d:%s · %s · %s '):format(
        i,
        session.tool.name,
        session_name(session),
        host.state(session)
      )
      if session.unread then unread = unread + 1 end
      total = total + vim.fn.strdisplaywidth(text)
      tabs[i] = ('%%#%s#%s'):format(
        s == session and 'TabLineSel' or 'TabLine',
        (text:gsub('%%', '%%%%'))
      )
    end
    if total > width then
      tabs = {
        ('%%#TabLineSel# %d/%d · %s%s '):format(
          host.index(s),
          #host.list,
          host.state(s),
          unread > 0 and (' · %d unread'):format(unread) or ''
        ),
      }
    end
    vim.wo[win][0].winbar = table.concat(tabs) .. '%#TabLineFill#'
    if vim.api.nvim_win_get_config(win).border then
      vim.api.nvim_win_set_config(win, {
        title = (' %s · %s '):format(
          s.tool.name,
          vim.fn.strtrans(vim.fn.fnamemodify(s.cwd, ':~'))
        ),
        title_pos = 'center',
      })
    end
  end

  ---@param focus boolean
  local function open(focus)
    local size = config.options.size[W.layout()]
    if W.layout() == 'right' then
      win = vim.api.nvim_open_win(buf, focus, {
        split = 'right',
        win = -1,
        width = math.max(1, math.floor(vim.o.columns * size)),
        style = 'minimal',
      })
      vim.wo[win][0].winfixwidth = true
      vim.wo[win][0].winfixbuf = true
      float.watch(win, nil, W.render)
      return
    end
    local function geometry()
      return float.geometry(function(columns, rows)
        return math.floor(columns * size), math.floor(rows * size)
      end)
    end
    win = vim.api.nvim_open_win(
      buf,
      focus,
      vim.tbl_extend('error', geometry(), { style = 'minimal' })
    )
    float.watch(win, geometry, W.render)
  end

  local function close_for_float()
    if W.layout() == 'float' then W.hide() end
  end

  ---@param s agent.Session
  ---@param focus? boolean
  ---@return boolean
  function W.show(s, focus)
    if not vim.api.nvim_buf_is_valid(s.buf) then
      return host.report('session is unavailable')
    end
    if focus ~= false or W.layout() == 'float' then
      config.options.on_open('agent', close_for_float)
    end
    local previous = vim.api.nvim_get_current_win()
    if not W.visible() or (focus ~= false and not W.here()) then W.hide() end
    if W.visible() then
      buf = s.buf
      vim.wo[win][0].winfixbuf = false
      vim.api.nvim_win_set_buf(win, buf)
      vim.wo[win][0].winfixbuf = W.layout() == 'right'
      if focus ~= false then vim.api.nvim_set_current_win(win) end
    else
      buf, return_win = s.buf, nil
      open(focus ~= false)
      vim.wo[win].winpinned = true
    end
    if focus ~= false and previous ~= win then return_win = previous end
    return true
  end

  function W.hide()
    if win and vim.api.nvim_win_is_valid(win) then
      local restore = vim.api.nvim_get_current_win() == win and return_win
      if not pcall(vim.api.nvim_win_close, win, true) then
        vim.wo[win][0].winfixbuf = false
        vim.wo[win][0].winfixwidth = false
        vim.wo[win].winpinned = false
        vim.wo[win][0].winbar = nil
        vim.api.nvim_win_set_config(win, { style = '' })
        vim.api.nvim_win_call(win, vim.cmd.enew)
      end
      if restore and vim.api.nvim_win_is_valid(restore) then
        vim.api.nvim_set_current_win(restore)
      end
    end
    win, buf, return_win = nil, nil, nil
  end

  function W.leave()
    if W.layout() == 'float' then return W.hide() end
    if not W.focused() then return end
    if return_win and vim.api.nvim_win_is_valid(return_win) then
      vim.api.nvim_set_current_win(return_win)
    else
      vim.cmd.wincmd('p')
    end
    if W.focused() then vim.cmd('topleft vnew') end
  end

  vim.api.nvim_create_autocmd({ 'TabEnter', 'WinEnter' }, {
    group = vim.api.nvim_create_augroup('agent.window', {}),
    desc = 'Mark the agent in view as read',
    callback = function()
      local s = host.current()
      if s and s.unread and W.shows(s) then W.render() end
    end,
  })

  return W
end

return window
