local M = {}

---@class agent.DraftHost
---@field target fun(project?: string): agent.Session?
---@field describe fun(s?: agent.Session): string
---@field capture fun(kind: string, opts: table): table?, string?
---@field snapshot fun(buf: integer): agent.Source?
---@field unchanged fun(source: agent.Source): boolean
---@field secret fun(buf: integer): boolean
---@field paste fun(s: agent.Session, text: string, snapshots: agent.Source[], opts: agent.DeliveryOptions): boolean
---@field report fun(message: string): false
---@field available fun(s: agent.Session): boolean
---@field targets fun(project: string): agent.Session[]
---@field project? fun(cwd?: string): string

---@param host agent.DraftHost
---@return table
function M.new(host)
  local D = {}
  local events = {}
  local model = require('agent.draft.model').new(host, events)
  local view = require('agent.draft.view').new(host, model)
  events.changed, events.refresh = view.changed, view.refresh

  D.refresh = view.refresh
  D.capture = model.capture
  D.stage_target = model.stage_target
  D.stage = model.stage
  D.paste_item = model.paste_item
  D.indexes = model.indexes

  local function discard()
    view.reset()
    model.clear()
  end

  local function source_project()
    return view.origin() or (host.project and host.project())
  end

  local function prompt_note(default, apply)
    local expected = model.revision()
    local responded = false
    vim.ui.input({ prompt = 'Draft note: ', default = default }, function(text)
      if responded then return end
      responded = true
      if text == nil then return end
      if model.revision() ~= expected then
        host.report('draft changed; note not saved')
        return
      end
      apply(text)
    end)
    return true
  end

  local function add(kind, opts, select_added)
    local source = source_project()
    local destination = host.target(source)
    local function stage(value)
      local item, err = model.capture(kind, value)
      if not item then return host.report(err) end
      local staged = model.stage(item, destination, false, source)
      if staged and select_added then view.select(#model.items()) end
      return staged
    end
    if model.full() then return host.report('draft is full (32 items)') end
    if kind == 'note' and opts.text == nil then
      return prompt_note(nil, function(text)
        stage({ text = text })
      end)
    end
    return stage(opts)
  end

  local function choose_target()
    local targets = host.targets(model.project() or source_project())
    if #targets == 0 then
      return host.report('no running sessions; start one with :Agent new')
    end
    local expected = model.revision()
    vim.ui.select(targets, {
      prompt = 'Paste draft into:',
      format_item = host.describe,
    }, function(s)
      if not s then return end
      if model.revision() ~= expected then
        return host.report('draft changed; target not updated')
      end
      if not host.available(s) then
        return host.report('session is no longer available')
      end
      model.retarget(s)
    end)
    return true
  end

  local function paste(focus)
    return model.paste(focus, discard)
  end

  local function remove(index)
    local current = view.current()
    if not model.remove(index) then return false end
    view.select(current > index and current - 1 or current)
    return true
  end

  local function move(index, step)
    if not model.move(index, step) then return false end
    view.select(index + step)
    return true
  end

  local function edit_note(index, text)
    local current = model.note_text(index)
    if not current then return host.report('choose a draft note to edit') end
    local function save(value)
      if not model.set_note(index, value) then return false end
      view.select(index)
      return true
    end
    if text ~= nil then return save(text) end
    return prompt_note(current, save)
  end

  local function recapture(index)
    if not model.recapture(index) then return false end
    view.select(index)
    return true
  end

  ---@type agent.DraftKey[]
  local keys = {
    {
      'p',
      function()
        paste(true)
      end,
      'Paste draft into the agent',
    },
    {
      'P',
      function()
        paste(false)
      end,
      'Paste draft without focusing the agent',
    },
    {
      'a',
      function()
        add('note', {}, true)
      end,
      'Add a draft note',
    },
    { 'e', edit_note, 'Edit a draft note', item = true },
    { 'r', recapture, 'Recapture a stale draft item', item = true },
    { 'd', remove, 'Remove draft item', item = true },
    {
      'J',
      function(row)
        move(row, 1)
      end,
      'Move draft item down',
      item = true,
    },
    {
      'K',
      function(row)
        move(row, -1)
      end,
      'Move draft item up',
      item = true,
    },
    { 't', choose_target, 'Change draft destination' },
  }

  function D.run(action, opts)
    opts = opts or {}
    if type(opts) ~= 'table' then
      return host.report('invalid draft options')
    end
    if action == nil or action == 'open' then return view.open(keys) end
    if action == 'add' then return add(opts.kind, opts) end
    if action == 'target' then return choose_target() end
    if action == 'paste' then return paste(opts.focus ~= false) end
    if action == 'edit' then return edit_note(opts.index, opts.text) end
    if action == 'recapture' then return recapture(opts.index) end
    if action == 'remove' then return remove(opts.index) end
    if action == 'up' then return move(opts.index, -1) end
    if action == 'down' then return move(opts.index, 1) end
    if action == 'discard' then
      discard()
      return true
    end
    return host.report('unknown draft action')
  end

  return D
end

return M
