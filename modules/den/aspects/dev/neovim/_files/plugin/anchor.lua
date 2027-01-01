local float = require('devastion.utils.float')
local secret = require('devastion.utils.secret')
local toolchain = require('devastion.utils.toolchain')
local util = require('devastion.utils')

---@return string
local function project()
  return toolchain.root(vim.fn.getcwd())
end

---@param root string
---@return string
local function store(root)
  return ('%s/anchors/%s'):format(vim.fn.stdpath('data'), vim.fn.sha256(root))
end

---@param root string
---@return string[]
local function read(root)
  local path = store(root)
  return vim.uv.fs_stat(path) and vim.fn.readfile(path) or {}
end

---@param root string
---@param files string[]
local function save(root, files)
  vim.fn.mkdir(vim.fs.dirname(store(root)), 'p')
  vim.fn.writefile(files, store(root))
end

---@param root string
---@param file? string
local function open(root, file)
  local path = file and vim.fs.abspath(file, { cwd = root })
  if not path or not vim.uv.fs_stat(path) then
    local reason = file and file .. ' does not exist' or 'No such anchor'
    util.warn(reason)
    return
  end
  local buf = vim.fn.bufadd(path)
  vim.bo[buf].buflisted = true
  vim.api.nvim_set_current_buf(buf)
end

local function add()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= '' or not vim.uv.fs_stat(path) then
    util.warn('No file to anchor')
  elseif secret.is_secret(0) then
    util.warn('Cannot anchor a secret file')
  else
    local root = project()
    local files = read(root)
    local file = vim.fs.relpath(root, path) or path
    if not vim.list_contains(files, file) then
      files[#files + 1] = file
      save(root, files)
    end
    vim.notify(('Anchor %d: %s'):format(vim.fn.index(files, file) + 1, file))
  end
end

local function menu()
  local root = project()
  local files = read(root)
  local path = vim.api.nvim_buf_get_name(0)
  local row = vim.fn.index(files, vim.fs.relpath(root, path) or path) + 1
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, files)
  local geometry = float.geometry(function()
    return 60, 9
  end)
  local win = vim.api.nvim_open_win(
    buf,
    true,
    vim.tbl_extend(
      'error',
      geometry,
      { title = ' Anchors ', style = 'minimal' }
    )
  )
  vim.wo[win].number = true
  vim.api.nvim_win_set_cursor(win, { math.max(row, 1), 0 })

  local function close()
    if vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
  end
  vim.api.nvim_create_autocmd('BufLeave', {
    group = util.group('anchor'),
    buf = buf,
    desc = 'Save the anchors',
    callback = function()
      local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      save(
        root,
        vim
          .iter(lines)
          :map(vim.trim)
          :filter(function(file)
            return file ~= ''
              and not secret.matches(vim.fs.abspath(file, { cwd = root }))
          end)
          :totable()
      )
      vim.schedule(close)
    end,
  })
  for _, lhs in ipairs({ 'q', '<Esc>', '<C-e>' }) do
    util.map('n', lhs, close, 'Close', { buf = buf })
  end
  util.map('n', '<CR>', function()
    local file = vim.trim(vim.api.nvim_get_current_line())
    close()
    open(root, file)
  end, 'Open anchor', { buf = buf })
  for index = 1, 9 do
    util.map('n', tostring(index), function()
      close()
      open(root, read(root)[index])
    end, 'Open anchor ' .. index, { buf = buf, nowait = true })
  end
end

util.map('n', '<leader>hh', add, 'Anchor file')
util.map('n', '<C-e>', menu, 'Anchors')
for index = 1, 9 do
  util.map('n', '<leader>' .. index, function()
    local root = project()
    open(root, read(root)[index])
  end, 'Anchor ' .. index)
end
