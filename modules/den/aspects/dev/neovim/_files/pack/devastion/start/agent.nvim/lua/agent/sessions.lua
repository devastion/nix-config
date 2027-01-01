---@class agent.Session
---@field buf integer
---@field job integer
---@field cwd string
---@field project string
---@field tool agent.Tool
---@field kind string
---@field label? string
---@field exit_code? integer
---@field running boolean
---@field settled boolean
---@field queue (fun())[]
---@field menu boolean
---@field serves table<string, true>
---@field used integer
---@field working boolean
---@field unread boolean
---@field began? integer
---@field changed? integer
---@field unseen? integer

local M = {}

function M.new()
  ---@type agent.Session[]
  local list = {}
  local active, uses = 0, 0
  local S = { list = list }

  function S.current()
    return list[active]
  end

  ---@param session agent.Session
  function S.index(session)
    for i, candidate in ipairs(list) do
      if candidate == session then return i end
    end
  end

  function S.select(index)
    active, uses = index, uses + 1
    list[index].used = uses
  end

  function S.step(offset)
    return (active + offset - 1) % #list + 1
  end

  ---@param filter fun(session: agent.Session): boolean
  ---@return agent.Session?
  function S.last(filter)
    local found ---@type agent.Session?
    for _, session in ipairs(list) do
      if filter(session) and (not found or session.used > found.used) then
        found = session
      end
    end
    return found
  end

  ---@param session agent.Session
  function S.add(session)
    list[#list + 1] = session
    S.select(#list)
  end

  ---@param session agent.Session
  function S.remove(session)
    local index = S.index(session)
    if not index then return false end
    table.remove(list, index)
    if index < active then
      active = active - 1
    elseif index == active then
      active = math.min(index, #list)
    end
    return true
  end

  return S
end

return M
