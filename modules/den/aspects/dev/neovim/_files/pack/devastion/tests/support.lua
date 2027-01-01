local support = { notices = {}, questions = {}, answers = {} }

vim.notify = function(message)
  table.insert(support.notices, message)
end

vim.ui.select = function(items, opts, on_choice)
  local labels = vim.tbl_map(opts.format_item or tostring, items)
  table.insert(support.questions, { prompt = opts.prompt, labels = labels })
  local wanted = table.remove(support.answers, 1)
  for index, label in ipairs(labels) do
    if wanted and label:find(wanted, 1, true) then
      return on_choice(items[index], index)
    end
  end
  on_choice(nil)
end

function support.reset()
  support.notices, support.questions, support.answers = {}, {}, {}
end

---@param text string
---@return boolean
function support.noticed(text)
  return vim.iter(support.notices):any(function(message)
    return message:find(text, 1, true) ~= nil
  end)
end

---@return string
function support.folder()
  local path = vim.fn.tempname()
  vim.fn.mkdir(path, 'p')
  return assert(vim.uv.fs_realpath(path))
end

---@param path string
---@param text string
function support.write(path, text)
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile(vim.split(text, '\n'), path)
end

---@param check fun(): any
---@param what string
function support.eventually(check, what)
  assert(vim.wait(5000, check, 20), 'timed out: ' .. what)
end

return support
