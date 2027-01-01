local models = {}

local levels =
  { 'default', 'off', 'minimal', 'low', 'medium', 'high', 'xhigh', 'max' }

---@param output string
---@return string[] providers
---@return table<string, { id: string, thinking: boolean }[]>
local function parse(output)
  local providers, found = {}, {}
  for line in output:gmatch('[^\r\n]+') do
    local provider, id, context, thinking =
      line:match('^(%S+)%s+(%S+)%s+(%S+)%s+%S+%s+(%S+)')
    if context and context:match('^%d') then
      if not found[provider] then
        found[provider] = {}
        providers[#providers + 1] = provider
      end
      table.insert(found[provider], { id = id, thinking = thinking == 'yes' })
    end
  end
  table.sort(providers)
  return providers, found
end

---@param cwd string
---@param use fun(arguments: string[])
---@param report fun(message: string)
function models.select(cwd, use, report)
  local command = { 'pi', '--offline', '--list-models' }
  local options = { cwd = cwd, text = true, timeout = 10000 }
  local function choose(result)
    if result.code ~= 0 then
      report('could not list models: ' .. vim.trim(result.stderr or ''))
      return
    end
    local providers, found = parse(result.stdout or '')
    if #providers == 0 then
      report('no models; sign in with /login')
      return
    end
    vim.ui.select(providers, { prompt = 'Provider:' }, function(provider)
      if not provider then return end
      vim.ui.select(found[provider], {
        prompt = 'Model:',
        format_item = function(model)
          return model.id
        end,
      }, function(model)
        if not model then return end
        local arguments = { '--provider', provider, '--model', model.id }
        if not model.thinking then return use(arguments) end
        vim.ui.select(levels, { prompt = 'Thinking level:' }, function(level)
          if not level then return end
          if level ~= 'default' then
            vim.list_extend(arguments, { '--thinking', level })
          end
          use(arguments)
        end)
      end)
    end)
  end
  vim.system(command, options, vim.schedule_wrap(choose))
end

return models
