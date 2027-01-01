local buffer = require('agent.buffer')
local config = require('agent.config')
local formats = require('agent.formats')

local delivery = {}

---@class agent.DeliveryOptions
---@field session? agent.Session
---@field cwd? string
---@field focus? boolean
---@field description? string
---@field validate? fun(): boolean
---@field on_paste? fun()
---@field path? string
---@field draft? boolean

---@class agent.DeliveryHost
---@field alive fun(s?: agent.Session): boolean
---@field index fun(s: agent.Session): integer?
---@field describe fun(s?: agent.Session): string
---@field report fun(message: string): false
---@field select fun(index?: integer): boolean?
---@field wait fun(s: agent.Session, run: fun()): boolean
---@field with_session fun(run: (fun(s: agent.Session): boolean?), opts?: { session?: agent.Session, cwd?: string, focus?: boolean }): boolean

---@param host agent.DeliveryHost
---@return table
function delivery.new(host)
  local D = {}

  ---@param s agent.Session
  ---@param text string
  ---@param snapshots agent.Source[]
  ---@param opts agent.DeliveryOptions
  ---@return boolean
  function D.paste(s, text, snapshots, opts)
    if not host.alive(s) then return host.report('session is stopped') end
    if #text > formats.MAX_BYTES then
      return host.report('context exceeds 128 KiB; choose a smaller selection')
    end
    local paths, keys = {}, {}
    local function track(name)
      paths[name], keys[name] = true, formats.path_key(name)
    end
    if opts.path then track(opts.path) end
    for _, source in ipairs(snapshots) do
      if
        source.name ~= ''
        and vim.api.nvim_buf_is_valid(source.buf)
        and vim.bo[source.buf].buftype == ''
      then
        track(source.name)
      end
    end
    local function secrets()
      local is_secret = config.options.is_secret
      local marked = {}
      if opts.path and is_secret(opts.path) then marked[opts.path] = true end
      local function mark(buf)
        if is_secret(buf) then marked[buf] = true end
      end
      for _, source in ipairs(snapshots) do
        mark(source.buf)
      end
      for _, aliases in pairs(formats.alias_buffers(paths)) do
        vim.iter(aliases):each(mark)
      end
      return marked
    end
    local queued = false
    local function valid()
      for _, source in ipairs(snapshots) do
        local same = buffer.unchanged(source)
          or queued
            and vim.api.nvim_buf_is_valid(source.buf)
            and vim.api.nvim_buf_get_name(source.buf) == source.name
        if not same then
          return host.report('context source changed; message not sent')
        end
      end
      for path, key in pairs(keys) do
        if formats.path_key(path) ~= key then
          return host.report('context file path changed; message not sent')
        end
      end
      if queued and not opts.draft then return true end
      return not opts.validate or opts.validate()
    end
    if not valid() then return false end

    local marked = secrets()
    local focus, description = opts.focus, opts.description or 'text'
    local function deliver()
      if not host.index(s) or not host.alive(s) then
        return host.report('session stopped before sending')
      end
      if not valid() then return false end
      for id in pairs(secrets()) do
        if not marked[id] then
          return host.report('context became secret; message not sent')
        end
      end
      if not s.settled then
        if not host.wait(s, deliver) then return false end
        queued = true
        if focus then
          focus = false
          host.select(host.index(s))
        else
          vim.notify(
            ('%s will be pasted into %s when it is ready'):format(
              (description:gsub('^%l', string.upper)),
              host.describe(s)
            )
          )
        end
        return true
      end
      local payload = '\27[200~' .. formats.paste_text(text) .. '\27[201~'
      local ok, sent = pcall(vim.fn.chansend, s.job, payload)
      if not ok or sent ~= #payload then
        return host.report('failed to send input')
      end
      if opts.on_paste then opts.on_paste() end
      if focus then
        host.select(host.index(s))
      else
        vim.notify(('Pasted %s into %s'):format(description, host.describe(s)))
      end
      return true
    end
    if next(marked) == nil then return deliver() end
    local answered = false
    vim.ui.select({ 'Cancel', 'Send once' }, {
      prompt = ('Paste a secret into %s?'):format(host.describe(s)),
    }, function(choice)
      if answered then return end
      answered = true
      if choice == 'Send once' then deliver() end
    end)
    return false
  end

  ---@param format string|fun(cwd: string, tool: agent.Tool): string
  ---@param sources integer[]
  ---@param opts agent.DeliveryOptions
  ---@return boolean
  function D.send(format, sources, opts)
    local snapshots = {}
    for _, buf in ipairs(sources) do
      local source = buffer.snapshot(buf)
      if not source then return host.report('invalid context source') end
      snapshots[#snapshots + 1] = source
    end
    return host.with_session(function(s)
      local text = type(format) == 'function' and format(s.cwd, s.tool)
        or format --[[@as string]]
      return D.paste(s, text, snapshots, opts)
    end, { session = opts.session, cwd = opts.cwd, focus = opts.focus })
  end

  return D
end

return delivery
