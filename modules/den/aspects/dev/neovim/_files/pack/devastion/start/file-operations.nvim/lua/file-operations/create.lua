local common = require('file-operations.common')
local config = require('file-operations.config')
local lsp = require('file-operations.lsp')

local create = {}

local plain_text = 'This would write plain text under the name of an encrypted'
  .. ' file; nothing done'

---@param path string
---@param write fun(): string? error
---@return boolean
local function create_with(path, write)
  if not common.mkdir(vim.fs.dirname(path)) then return false end
  local items = { { path = path } }
  local apply = lsp.will('Create', items)
  local err = write()
  if err then
    common.fail(('Could not create %s: %s'):format(common.tilde(path), err))
    return false
  end
  local changed = apply()
  lsp.did('Create', items)
  lsp.offer_save(changed)
  return true
end

---@param path string
---@param content string
---@param mode string
---@return boolean
local function write_new(path, content, mode)
  return create_with(path, function()
    local file, err = vim.uv.fs_open(path, 'wx', tonumber(mode, 8))
    if not file then return err end
    local written, write_err = vim.uv.fs_write(file, content)
    vim.uv.fs_close(file)
    if written ~= #content then
      vim.uv.fs_unlink(path)
      return write_err or 'the disk is full'
    end
  end)
end

---@param prompt string
---@param dir string
---@param value? string
local function ask_new_file(prompt, dir, value)
  common.input(value, { prompt = prompt, completion = 'file' }, function(name)
    local path = common.absolute(name, dir)
    if vim.uv.fs_lstat(path) then
      common.warn(name .. ' already exists; opening it')
    elseif not common.encrypted(path) then
      if not write_new(path, '', '644') then return end
      vim.notify('Created ' .. name)
    end
    common.edit(path)
  end)
end

---@param name? string
function create.new_file(name)
  ask_new_file('New file: ', common.buffer_dir(), name)
end

---@param name? string
function create.new_in_cwd(name)
  ask_new_file('New file (relative to cwd): ', vim.fn.getcwd(), name)
end

---@param target? string
function create.duplicate(target)
  local source = common.current_file()
  if not source then return end
  if vim.bo.modified then
    common.warn('The buffer has unsaved changes; duplicating the saved file')
  end
  local name = vim.fs.basename(source)
  local opts = { prompt = 'Duplicate to: ', default = name }
  common.input(target, opts, function(new_name)
    if new_name == name then return end
    local path = common.absolute(new_name, vim.fs.dirname(source))
    if vim.uv.fs_lstat(path) then
      return common.warn(new_name .. ' already exists; nothing copied')
    end
    if common.encrypted(path) and not common.encrypted(source) then
      return common.warn(plain_text)
    end
    local copied = create_with(path, function()
      return select(2, vim.uv.fs_copyfile(source, path, { excl = true }))
    end)
    if not copied then return end
    vim.notify('Duplicated to ' .. new_name)
    common.edit(path)
  end)
end

---@param first integer
---@param last integer
---@param target? string
function create.move_lines(first, last, target)
  local buf = vim.api.nvim_get_current_buf()
  if not vim.bo.modifiable then
    return common.warn('The buffer is not modifiable')
  end
  local lines = vim.api.nvim_buf_get_lines(buf, first - 1, last, false)
  local tick = vim.b[buf].changedtick
  local dir = common.buffer_dir()
  local is_secret = config.options.is_secret(buf)

  ---@return boolean
  local function unchanged()
    return vim.api.nvim_buf_is_valid(buf) and vim.b[buf].changedtick == tick
  end

  local function move()
    local opts = { prompt = 'Move lines to file: ', completion = 'file' }
    common.input(target, opts, function(name)
      local path = common.absolute(name, dir)
      if common.encrypted(path) then return common.warn(plain_text) end
      if vim.uv.fs_lstat(path) then
        return common.warn(name .. ' already exists; nothing moved')
      end
      if not unchanged() then
        return common.warn('The buffer changed; nothing moved')
      end
      local content = table.concat(lines, '\n') .. '\n'
      if not write_new(path, content, is_secret and '600' or '644') then
        return
      end
      if not unchanged() then
        return common.warn(
          'Wrote ' .. name .. ', but the buffer changed; lines kept'
        )
      end
      vim.api.nvim_buf_set_lines(buf, first - 1, last, false, {})
      vim.notify('Moved lines to ' .. name)
    end)
  end

  if not is_secret then return move() end
  vim.ui.select({ 'Cancel', 'Export once' }, {
    prompt = 'This buffer holds secrets. Export these lines?',
  }, function(choice)
    if choice == 'Export once' then move() end
  end)
end

return create
