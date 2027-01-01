local buffer = require('agent.buffer')
local capture = require('agent.capture')
local config = require('agent.config')

local context = {}

---@class agent.ContextHost
---@field target fun(project?: string): agent.Session?
---@field alive fun(s?: agent.Session): boolean
---@field index fun(s: agent.Session): integer?
---@field state fun(s: agent.Session): string
---@field describe fun(s?: agent.Session): string
---@field report fun(message: string): false
---@field default_directory fun(): string
---@field project_for fun(cwd?: string): string
---@field ordered_sessions fun(project: string, filter: fun(s: agent.Session): boolean): agent.Session[]
---@field with_session fun(run: (fun(s: agent.Session): boolean?), opts?: { cwd?: string }): boolean
---@field paste fun(s: agent.Session, text: string, snapshots: agent.Source[], opts: agent.DeliveryOptions): boolean

---@param host agent.ContextHost
---@return table
function context.new(host)
  local C = {}
  local draft ---@type table?
  local describe, report = host.describe, host.report

  ---@param project string
  ---@return agent.Session[]
  local function running_targets(project)
    return host.ordered_sessions(project, host.alive)
  end

  ---@return table
  local function get_draft()
    if not draft then
      draft = require('agent.draft').new({
        target = host.target,
        describe = function(s)
          return s and ('%s [%s]'):format(describe(s), host.state(s))
            or 'No destination selected'
        end,
        capture = capture.draft,
        snapshot = buffer.snapshot,
        unchanged = buffer.unchanged,
        secret = function(buf)
          return config.options.is_secret(buf)
        end,
        paste = host.paste,
        report = report,
        available = function(s)
          return host.index(s) ~= nil and host.alive(s)
        end,
        targets = running_targets,
        project = host.project_for,
      })
    end
    return draft
  end

  ---@param action? string
  ---@param opts? table
  function C.draft(action, opts)
    return get_draft().run(action, opts)
  end

  ---@param opts? { kind?: string, range?: integer[] }
  function C.context(opts)
    opts = opts or {}
    local kind = opts.kind or (opts.range and 'selection' or 'file')
    local composer = get_draft()
    local item, err = composer.capture(kind, opts)
    if not item then return report(err) end
    local cwd = host.default_directory()
    local project = host.project_for(cwd)

    ---@param target? agent.Session
    ---@param explicit boolean
    local function menu(target, explicit)
      local staged = composer.stage_target(target, explicit)
      local labels = {
        paste = 'Paste now → '
          .. (
            not target and #running_targets(project) > 0 and 'choose an agent'
            or describe(target)
          ),
        stage = 'Stage for review'
          .. (staged and ' → ' .. describe(staged) or ''),
        target = 'Choose destination…',
      }
      vim.ui.select({ 'paste', 'stage', 'target' }, {
        prompt = 'Agent context: ' .. kind,
        format_item = function(action)
          return labels[action]
        end,
      }, function(action)
        if not action then return end
        if action == 'target' then
          local choices = running_targets(project)
          if #choices == 0 then
            report('no running sessions')
            return
          end
          vim.ui.select(choices, {
            prompt = 'Context destination:',
            format_item = describe,
          }, function(choice)
            if choice then menu(choice, true) end
          end)
          return
        end
        if target and not host.alive(target) then
          report('session is no longer available')
          return
        end
        if action == 'stage' then
          composer.stage(item, target, explicit, project)
        elseif target then
          composer.paste_item(item, target)
        else
          host.with_session(function(s)
            return composer.paste_item(item, s)
          end, { cwd = cwd })
        end
      end)
    end
    menu(host.target(project), false)
  end

  function C.refresh()
    if draft then draft.refresh() end
  end

  ---@param action string
  ---@return string[]
  function C.indexes(action)
    return draft and draft.indexes(action) or {}
  end

  return C
end

return context
