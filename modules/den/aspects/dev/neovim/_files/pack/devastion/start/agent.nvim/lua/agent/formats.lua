local tools = require('agent.tools')

local M = {}

M.LIMIT = 100
M.MAX_BYTES = 128 * 1024

function M.path_key(path)
  return vim.uv.fs_realpath(path) or vim.fs.normalize(path, { plain = true })
end

local function file_id(name)
  local stat = vim.uv.fs_stat(name)
  if stat and stat.type == 'file' then
    return ('%.0f:%.0f'):format(stat.dev, stat.ino)
  end
end

---@param paths table<string, true>
---@return table<string, integer[]>
function M.alias_buffers(paths)
  local result, keys, ids = {}, {}, {}
  if next(paths) == nil then return result end
  for name in pairs(paths) do
    keys[name], ids[name] = M.path_key(name), file_id(name)
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if name ~= '' and vim.bo[buf].buftype == '' then
      local key, id = M.path_key(name), file_id(name)
      for target, target_key in pairs(keys) do
        if key == target_key or (id and id == ids[target]) then
          local matches = result[target] or {}
          matches[#matches + 1] = buf
          result[target] = matches
        end
      end
    end
  end
  return result
end

function M.paste_text(text)
  return (text:gsub('[%z\1-\8\11-\31\127]', ''))
end

function M.count(n, singular)
  return ('%d %s%s'):format(n, singular, n == 1 and '' or 's')
end

local function more(lines, total)
  if total > M.LIMIT then
    lines[#lines + 1] = ('- … %d more'):format(total - M.LIMIT)
  end
end

function M.region(region)
  local buf = region.buf
  local ok, lines = pcall(vim.fn.getregion, region.from, region.to, {
    type = region.type,
    exclusive = region.exclusive,
  })
  if not ok then return nil end
  local text = table.concat(lines, '\n')
  local longest = 2
  for run in text:gmatch('`+') do
    longest = math.max(longest, #run)
  end
  local fence = ('`'):rep(longest + 1)
  local body = ('%s%s\n%s\n%s\n'):format(
    fence,
    vim.bo[buf].filetype,
    text,
    fence
  )
  local name = vim.api.nvim_buf_get_name(buf)
  local first = math.min(region.from[2], region.to[2])
  local last = math.max(region.from[2], region.to[2])
  return function(cwd, tool)
    if name == '' then return body end
    return tools.reference(tool, cwd, name, first, last) .. '\n' .. body
  end,
    first,
    last
end

function M.diagnostics(buf, opts)
  local diagnostics = vim.diagnostic.get(buf, opts)
  table.sort(diagnostics, function(a, b)
    if a.lnum ~= b.lnum then return a.lnum < b.lnum end
    return a.severity < b.severity
  end)
  return diagnostics
end

local function diagnostic_line(d, with_line)
  return ('- %s%s%s: %s'):format(
    with_line and ('L%d '):format(d.lnum + 1) or '',
    vim.diagnostic.severity[d.severity] or 'UNKNOWN',
    d.source and (' (' .. d.source .. ')') or '',
    d.message
  )
end

function M.diagnostic_list(header, diagnostics, with_line)
  local lines = { header }
  for i = 1, math.min(M.LIMIT, #diagnostics) do
    lines[#lines + 1] = diagnostic_line(diagnostics[i], with_line ~= false)
  end
  more(lines, #diagnostics)
  return table.concat(lines, '\n') .. '\n'
end

function M.quickfix(items)
  local entries, sources, seen, invalid = {}, {}, {}, false
  for i = 1, math.min(M.LIMIT, #items) do
    local item = items[i]
    local text = vim.trim((item.text or ''):gsub('%s*\n%s*', ' '))
    local source = item.bufnr
    local name = ''
    if source and source > 0 then
      if not vim.api.nvim_buf_is_valid(source) then
        invalid = true
      else
        name = vim.api.nvim_buf_get_name(source)
        if not seen[source] then
          sources[#sources + 1], seen[source] = source, true
        end
      end
    end
    if item.valid == 1 and name ~= '' then
      entries[#entries + 1] = { name = name, line = item.lnum, text = text }
    elseif text ~= '' then
      entries[#entries + 1] = { text = text }
    end
  end
  entries.total = #items
  return entries, sources, invalid
end

function M.quickfix_text(entries, cwd, tool)
  local lines = {}
  for i, entry in ipairs(entries) do
    lines[i] = entry.name
        and ('- %s: %s'):format(
          tools.reference(tool, cwd, entry.name, entry.line),
          entry.text
        )
      or '- ' .. entry.text
  end
  more(lines, entries.total)
  return table.concat(lines, '\n') .. '\n'
end

return M
