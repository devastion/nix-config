local toolchain = {
  manifests = { 'package.json', 'package.json5' },
}

---@param from string
---@param names string[]
---@return string text of the nearest file with one of the names, empty when there is none
function toolchain.nearest_text(from, names)
  local folder = vim.fs.dirname(from)
  local file = vim.fs.find(names, { path = folder, upward = true })[1]
  return file and vim.fn.readblob(file) or ''
end

---@param from? string
---@return string
function toolchain.root(from)
  local file = vim.api.nvim_buf_get_name(0)
  local start = from or (vim.bo.buftype == '' and file ~= '' and file)
  return start and vim.fs.root(start, '.git')
    or vim.fs.root(vim.fn.getcwd(), '.git')
    or vim.fn.getcwd()
end

---@param folder string
---@return string?
function toolchain.venv(folder)
  local python = folder .. '/.venv/bin/python'
  if vim.fn.executable(python) ~= 1 then return end
  local ok, git = pcall(
    vim.system,
    { 'git', '-C', folder, 'ls-files', '--', '.venv' },
    { text = true }
  )
  local listed = ok and git:wait() or { code = 1 }
  if listed.code == 0 and listed.stdout ~= '' then
    vim.notify_once(
      ('%s/.venv is tracked by git, so its Python is not used'):format(folder),
      vim.log.levels.WARN
    )
    return
  end
  return python
end

---@param from string
---@return string
function toolchain.python(from)
  local folder = vim.fs.root(from, '.venv')
  return folder and toolchain.venv(folder) or 'python3'
end

---@param from string
---@return boolean
function toolchain.uses_vite_plus(from)
  return vim.fn.executable('vp') == 1
    and vim.fs.root(from, 'node_modules/vite-plus') ~= nil
end

---@param buf integer
---@return boolean
function toolchain.is_deno(buf)
  local deno = false
  vim.lsp.config.denols.root_dir(buf, function()
    deno = true
  end)
  return deno
end

return toolchain
