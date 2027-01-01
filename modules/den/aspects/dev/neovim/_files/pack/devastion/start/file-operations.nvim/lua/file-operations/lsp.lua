local lsp = {}

---@class file_operations.Item
---@field path string
---@field to? string

---@param filter lsp.FileOperationFilter
---@param item file_operations.Item
---@return boolean
local function filter_matches(filter, item)
  local pattern = filter.pattern
  if filter.scheme and filter.scheme ~= 'file' then return false end
  if pattern.matches == 'folder' then return false end
  local glob, path = pattern.glob, item.path
  if vim.tbl_get(pattern, 'options', 'ignoreCase') then
    glob, path = glob:lower(), path:lower()
  end
  local ok, peg = pcall(vim.glob.to_lpeg, glob)
  return ok and peg:match(path) ~= nil
end

---@param operation string
---@param items file_operations.Item[]
---@param send fun(client: vim.lsp.Client, method: string, params: table)
local function each_client(operation, items, send)
  local method = 'workspace/' .. operation .. 'Files'
  for _, client in ipairs(vim.lsp.get_clients({ method = method })) do
    local filters = vim.tbl_get(
      client.server_capabilities,
      'workspace',
      'fileOperations',
      operation,
      'filters'
    ) or {}
    local files = {}
    for _, item in ipairs(items) do
      local wanted = #filters == 0
        or vim.iter(filters):any(function(filter)
          return filter_matches(filter, item)
        end)
      if wanted then
        local uri = vim.uri.from_fname(item.path)
        files[#files + 1] = item.to
            and { oldUri = uri, newUri = vim.uri.from_fname(item.to) }
          or { uri = uri }
      end
    end
    if #files > 0 then send(client, method, { files = files }) end
  end
end

---@param uri string
---@param items file_operations.Item[]
---@return string
local function moved(uri, items)
  if not vim.startswith(uri, 'file:') then return uri end
  local path = vim.uri.to_fname(uri)
  for _, item in ipairs(items) do
    if item.to and path == item.path then return vim.uri.from_fname(item.to) end
  end
  return uri
end

---@param edit lsp.WorkspaceEdit
---@param items file_operations.Item[]
local function retarget(edit, items)
  if edit.changes then
    local changes = {}
    for uri, text_edits in pairs(edit.changes) do
      changes[moved(uri, items)] = text_edits
    end
    edit.changes = changes
  end
  for _, change in ipairs(edit.documentChanges or {}) do
    if change.textDocument then
      change.textDocument.uri = moved(change.textDocument.uri, items)
    end
  end
end

---@param edit lsp.WorkspaceEdit
---@return integer[]
local function edited_buffers(edit)
  local uris = vim.tbl_keys(edit.changes or {})
  for _, change in ipairs(edit.documentChanges or {}) do
    if change.textDocument then uris[#uris + 1] = change.textDocument.uri end
  end
  return vim.tbl_map(vim.uri.to_buf, uris)
end

---@class file_operations.Changed
---@field unsaved integer[]
---@field mixed integer[]

---@param kind 'Create'|'Rename'|'Delete'
---@param items file_operations.Item[]
---@return fun(): file_operations.Changed apply
function lsp.will(kind, items)
  local edits = {} ---@type { edit: lsp.WorkspaceEdit, encoding: string }[]
  each_client('will' .. kind, items, function(client, method, params)
    local response, err = client:request_sync(method, params, 1000)
    err = err or response and response.err and response.err.message
    if err then
      local message = ('%s: %s failed: %s'):format(client.name, method, err)
      vim.notify(message, vim.log.levels.WARN)
    elseif response and response.result then
      edits[#edits + 1] =
        { edit = response.result, encoding = client.offset_encoding }
    end
  end)
  return function()
    local was_modified = {} ---@type table<integer, boolean>
    for _, item in ipairs(edits) do
      retarget(item.edit, items)
      for _, buf in ipairs(edited_buffers(item.edit)) do
        if was_modified[buf] == nil then
          was_modified[buf] = vim.bo[buf].modified
        end
      end
      vim.lsp.util.apply_workspace_edit(item.edit, item.encoding)
    end
    local changed = { unsaved = {}, mixed = {} }
    for buf, modified in pairs(was_modified) do
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].modified then
        table.insert(modified and changed.mixed or changed.unsaved, buf)
      end
    end
    return changed
  end
end

---@param count integer
---@return string
local function files(count)
  return ('%d file%s'):format(count, count == 1 and '' or 's')
end

---@param bufs integer[]
local function save(bufs)
  for _, buf in ipairs(bufs) do
    if vim.api.nvim_buf_is_valid(buf) then
      local ok, err = pcall(vim.api.nvim_buf_call, buf, function()
        vim.cmd('silent update')
      end)
      if not ok then vim.notify('Not saved: ' .. err, vim.log.levels.ERROR) end
    end
  end
end

---@param changed file_operations.Changed
function lsp.offer_save(changed)
  if #changed.mixed > 0 then
    vim.notify(
      ('Also updated %s with earlier unsaved changes; save them yourself'):format(
        files(#changed.mixed)
      ),
      vim.log.levels.WARN
    )
  end
  if #changed.unsaved == 0 then return end
  vim.schedule(function()
    vim.ui.select({ 'Save', 'Leave unsaved' }, {
      prompt = ('The language server updated %s. Save?'):format(
        files(#changed.unsaved)
      ),
    }, function(choice)
      if choice == 'Save' then save(changed.unsaved) end
    end)
  end)
end

---@param kind 'Create'|'Rename'|'Delete'
---@param items file_operations.Item[]
function lsp.did(kind, items)
  each_client('did' .. kind, items, function(client, method, params)
    client:notify(method, params)
  end)
end

return lsp
