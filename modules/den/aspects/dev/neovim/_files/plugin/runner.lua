local toolchain = require('devastion.utils.toolchain')
local util = require('devastion.utils')

local levels = vim.log.levels
local timeout = 30000
local commands = {
  bash = { 'bash' },
  go = { 'go', 'run' },
  javascript = { 'node' },
  php = { 'php' },
  python = { 'python3' },
  sh = { 'sh' },
  typescript = { 'node' },
  zsh = { 'zsh' },
}

---@param text string
---@param title string
---@param level? integer
local function show(text, title, level)
  text = vim.trim(text)
  if text == '' then text = 'No output' end
  local lines = vim.split(text, '\n')
  if #lines <= 20 and #text <= 1000 then
    vim.notify(title .. '\n' .. text, level)
    return
  end
  local _, win = vim.lsp.util.open_floating_preview(lines, '', {
    title = title,
    relative = 'editor',
    max_width = math.floor(vim.o.columns * 0.8),
    max_height = math.floor(vim.o.lines * 0.7),
    close_events = {},
  })
  vim.api.nvim_set_current_win(win)
end

---@param code string
---@param filetype string
local function run_inside(code, filetype)
  local failed = false
  if filetype == 'lua' then
    local chunk, problem = load(code, '=runner')
    if not chunk then
      show(problem or '', 'Lua error', levels.ERROR)
      return
    end
    ---@param ok boolean
    ---@param ... any
    local function report(ok, ...)
      failed = not ok
      if select('#', ...) > 0 then vim.print(...) end
    end
    function _G.devastion_runner_chunk()
      report(xpcall(chunk, debug.traceback))
    end
    code = 'lua devastion_runner_chunk()'
  end
  local ok, result = pcall(vim.api.nvim_exec2, code, { output = true })
  _G.devastion_runner_chunk = nil
  failed = failed or not ok
  show(
    ok and result.output or tostring(result),
    failed and 'Error' or 'Output',
    failed and levels.ERROR or levels.INFO
  )
end

---@param first integer
---@param last integer
local function run(first, last)
  local buf = vim.api.nvim_get_current_buf()
  if require('devastion.utils.secret').is_secret(buf) then
    util.warn('Secret files are never run')
    return
  end
  local lines = vim.api.nvim_buf_get_lines(buf, first - 1, last, false)
  local code = table.concat(lines, '\n') .. '\n'
  local filetype = vim.bo[buf].filetype
  if filetype == 'lua' or filetype == 'vim' then
    local question = ('Run %d lines of %s inside Neovim?'):format(
      #lines,
      filetype
    )
    if vim.fn.confirm(question, '&Yes\n&No', 2) == 1 then
      run_inside(code, filetype)
    end
    return
  end

  if filetype == 'sh' and vim.b[buf].is_bash then filetype = 'bash' end
  local command = vim.deepcopy(commands[filetype])
  if not command then
    util.warn('Nothing runs files of type ' .. filetype)
    return
  end
  local path = vim.api.nvim_buf_get_name(buf)
  if filetype == 'python' then command[1] = toolchain.python(path) end
  if vim.fn.executable(command[1]) == 0 then
    util.warn(command[1] .. ' is not installed')
    return
  end
  local whole = #lines == vim.api.nvim_buf_line_count(buf)
    and not vim.bo[buf].modified
    and vim.uv.fs_stat(path) ~= nil
  if whole then
    command[#command + 1] = path
  elseif filetype == 'go' then
    util.warn('Go runs only a whole, saved file')
    return
  end
  local folder = vim.fs.dirname(path)
  vim.system(
    command,
    {
      stdin = not whole and code or nil,
      cwd = vim.fn.isdirectory(folder) == 1 and folder or nil,
      text = true,
      timeout = timeout,
    },
    vim.schedule_wrap(function(result)
      if result.code == 0 then
        show(result.stdout .. result.stderr, 'Output', levels.INFO)
        return
      end
      local title = result.code == 124 and 'Stopped after 30 seconds'
        or ('Error (exit code %d)'):format(result.code)
      show(result.stdout .. result.stderr, title, levels.ERROR)
    end)
  )
end

vim.api.nvim_create_user_command('Runner', function(arguments)
  run(arguments.line1, arguments.line2)
end, { range = '%', desc = 'Run the file or the selected lines' })
util.map('n', '<leader>cx', '<Cmd>Runner<CR>', 'Run file')
util.map('x', '<leader>cx', ':Runner<CR>', 'Run selected lines')
