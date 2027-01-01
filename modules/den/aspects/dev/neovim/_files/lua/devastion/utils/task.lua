local task = {}

local running = {} ---@type table<string, vim.async.Task>

---@param name string
---@return boolean
function task.is_running(name)
  return running[name] ~= nil and not running[name]:completed()
end

---@param name string
---@return boolean stopped whether the task was running
function task.stop(name)
  if not task.is_running(name) then return false end
  running[name]:close()
  return true
end

---@param name string a second task with the same name replaces the first
---@param work async fun()
function task.start(name, work)
  task.stop(name)
  local current = vim.async.run(work)
  running[name] = current
  current:on_complete(function(err)
    if err ~= nil and err ~= 'closed' then error(current:traceback(err), 0) end
  end)
end

---@async
---@param command string[]
---@param opts? vim.SystemOpts
---@return vim.SystemCompleted
function task.system(command, opts)
  local result = vim.async.await(3, vim.system, command, opts or {})
  vim.async.await(vim.schedule)
  return result
end

return task
