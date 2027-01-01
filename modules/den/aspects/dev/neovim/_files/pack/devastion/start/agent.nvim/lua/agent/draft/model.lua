local M = {}

local formats = require('agent.formats')

local MAX_ITEMS = 32
local MAX_BYTES = formats.MAX_BYTES
local kinds = { file = true, selection = true, quickfix = true, note = true }

local path_key = formats.path_key

---@param text string
---@return string
local function clean(text)
  return (formats.paste_text(text):gsub('\n+$', ''))
end

---@class agent.DraftEvents
---@field changed fun()
---@field refresh fun()

---@param host agent.DraftHost
---@param events agent.DraftEvents
---@return table
function M.new(host, events)
  local D = {}
  local items, revision = {}, 0
  local target, project

  local function changed()
    revision = revision + 1
    events.changed()
  end

  local function release(item)
    if item.release then item.release() end
  end

  function D.items()
    return items
  end

  function D.revision()
    return revision
  end

  function D.target()
    return target
  end

  function D.project()
    return project
  end

  function D.full()
    return #items >= MAX_ITEMS
  end

  function D.retarget(s)
    target = s
    changed()
  end

  function D.aliases()
    local paths = {}
    for _, item in ipairs(items) do
      for path in pairs(item.source_paths) do
        paths[path] = true
      end
    end
    return formats.alias_buffers(paths)
  end

  function D.status(item, alias_buffers)
    local stale = item.valid and item.valid() or nil
    local unknown, secret = false, {}
    if item.path and path_key(item.path) ~= item.path_key then
      stale, unknown = 'file path changed', true
    end
    for _, source in ipairs(item.snapshots) do
      if not vim.api.nvim_buf_is_valid(source.buf) then
        stale, unknown = stale or 'source buffer deleted', true
      else
        if not host.unchanged(source) then
          stale = stale
            or (
              vim.api.nvim_buf_get_name(source.buf) ~= source.name
                and 'source renamed'
              or 'source edited'
            )
        end
        if host.secret(source.buf) then secret[source.buf] = true end
      end
    end
    for path in pairs(item.source_paths) do
      for _, source in ipairs(alias_buffers[path] or {}) do
        if host.secret(source) then secret[source] = true end
      end
    end
    return stale, secret, unknown
  end

  local status = D.status

  function D.part(item)
    return clean(item.format(target and target.cwd, target and target.tool))
  end

  function D.clear()
    for _, item in ipairs(items) do
      release(item)
    end
    items, target, project = {}, nil, nil
    changed()
  end

  local function note(text)
    if type(text) ~= 'string' or vim.trim(clean(text)) == '' then
      return nil, 'draft note is empty or invalid'
    end
    return {
      title = 'Note',
      sources = {},
      text = text,
      format = function()
        return text
      end,
    }
  end

  local function prepare(item, kind)
    item.kind, item.snapshots, item.source_paths = kind, {}, {}
    if item.path then item.path_key = path_key(item.path) end
    for _, source in ipairs(item.sources) do
      local captured = host.snapshot(source)
      if not captured then return nil, 'invalid context source' end
      item.snapshots[#item.snapshots + 1] = captured
      if captured.name ~= '' and vim.bo[captured.buf].buftype == '' then
        item.source_paths[captured.name] = true
      end
    end
    return item
  end

  local function fits(item, replace)
    local bytes = #item.format()
    for i, other in ipairs(items) do
      if i ~= replace then bytes = bytes + #other.format() + 2 end
    end
    return bytes <= MAX_BYTES or host.report('draft would exceed 128 KiB')
  end

  function D.capture(kind, opts)
    if not kinds[kind] then
      return nil, 'expected file, selection, quickfix, or note'
    end
    local item, err
    if kind == 'note' then
      item, err = note(opts.text)
    else
      item, err = host.capture(kind, opts)
    end
    if not item then return nil, err end
    return prepare(item, kind)
  end

  function D.stage_target(fallback, explicit)
    if target or (#items > 0 and not explicit) then return target end
    return fallback
  end

  function D.stage(item, destination, explicit, source_project)
    if #items >= MAX_ITEMS then
      return host.report('draft is full (32 items)')
    end
    if explicit and D.stage_target(destination, true) ~= destination then
      return host.report(
        'draft has a different destination; use :Agent draft target to retarget it'
      )
    end
    local stale = status(item, {})
    if stale then
      return host.report(
        'context source changed (' .. stale .. '); nothing staged'
      )
    end
    if not fits(item) then return false end
    if item.track then item.track() end
    if #items == 0 or explicit then target = target or destination end
    if #items == 0 then project = source_project end
    items[#items + 1] = item
    changed()
    vim.notify(
      ('Draft has %d item%s'):format(#items, #items == 1 and '' or 's'),
      vim.log.levels.INFO
    )
    return true
  end

  local function deliver(entries, destination, opts, label)
    local parts, sources, seen = {}, {}, {}
    local function collect(source)
      if not seen[source.buf] then
        sources[#sources + 1], seen[source.buf] = source, true
      end
    end
    for i, item in ipairs(entries) do
      local reason = status(item, {})
      if reason then
        events.refresh()
        return host.report(
          ('%s is stale (%s); recapture or stage again'):format(
            label(i),
            reason
          )
        )
      end
      for _, source in ipairs(item.snapshots) do
        collect(source)
      end
      parts[i] = item.format(
        destination and destination.cwd,
        destination and destination.tool
      )
      if opts.draft then parts[i] = clean(parts[i]) end
    end
    local validate = opts.validate
    opts.validate = function()
      if validate and not validate() then return false end
      for i, item in ipairs(entries) do
        if status(item, {}) then
          return host.report(('%s is stale; nothing pasted'):format(label(i)))
        end
      end
      return true
    end
    return host.paste(destination, table.concat(parts, '\n\n'), sources, opts)
  end

  function D.paste_item(item, destination)
    return deliver({ item }, destination, {
      focus = true,
    }, function()
      return 'context'
    end)
  end

  function D.paste(focus, on_paste)
    if #items == 0 then return host.report('draft is empty') end
    if not target or not host.available(target) then
      return host.report(
        'choose a running destination with :Agent draft target'
      )
    end
    local expected = revision
    return deliver(items, target, {
      draft = true,
      focus = focus,
      description = ('a draft (%d item%s)'):format(
        #items,
        #items == 1 and '' or 's'
      ),
      validate = function()
        return revision == expected
          or host.report('draft changed; nothing pasted')
      end,
      on_paste = on_paste,
    }, function(i)
      return 'draft item ' .. i
    end)
  end

  local function index_ok(index)
    return type(index) == 'number'
      and index >= 1
      and index <= #items
      and index % 1 == 0
  end

  function D.remove(index)
    if not index_ok(index) then return host.report('unknown draft item') end
    release(table.remove(items, index))
    changed()
    return true
  end

  function D.move(index, step)
    if not index_ok(index) or not index_ok(index + step) then
      return host.report('cannot move that draft item')
    end
    items[index], items[index + step] = items[index + step], items[index]
    changed()
    return true
  end

  local function replace(index, item, kind)
    local prepared, err = prepare(item, kind)
    if not prepared then return host.report(err) end
    if not fits(prepared, index) then return false end
    if prepared.track then prepared.track() end
    release(items[index])
    items[index] = prepared
    changed()
    return true
  end

  function D.note_text(index)
    if not index_ok(index) or items[index].kind ~= 'note' then return nil end
    return items[index].text
  end

  function D.set_note(index, text)
    local item, err = note(text)
    if not item then return host.report(err) end
    return replace(index, item, 'note')
  end

  function D.recapture(index)
    if not index_ok(index) then return host.report('unknown draft item') end
    local original = items[index]
    local reason = status(original, {})
    if not reason then return host.report('draft item is not stale') end
    if not original.recapture or reason == 'file path changed' then
      return host.report(
        'original source cannot be recaptured; stage a new item'
      )
    end
    local item, err = original.recapture()
    if not item then return host.report(err) end
    return replace(index, item, original.kind)
  end

  function D.indexes(action)
    local indexes = {}
    local first = action == 'up' and 2 or 1
    local last = #items - (action == 'down' and 1 or 0)
    for i = first, last do
      local item = items[i]
      if
        (action ~= 'edit' or item.kind == 'note')
        and (action ~= 'recapture' or (item.recapture and status(item, {})))
      then
        indexes[#indexes + 1] = tostring(i)
      end
    end
    return indexes
  end

  return D
end

return M
