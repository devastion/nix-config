local support = require('support')

require('file-operations.config').setup({
  is_secret = function()
    return false
  end,
})

---@param path string
---@return string
local function read(path)
  return table.concat(vim.fn.readfile(path), '\n')
end

---@param edits fun(): table
---@return integer client
local function server(edits)
  return assert(vim.lsp.start({
    name = 'stub',
    cmd = function()
      return {
        request = function(method, _, callback)
          if method == 'initialize' then
            callback(nil, {
              capabilities = {
                workspace = {
                  fileOperations = { willRename = { filters = {} } },
                },
              },
            })
          elseif method == 'workspace/willRenameFiles' then
            callback(nil, { changes = edits() })
          else
            callback(nil, nil)
          end
          return true, 1
        end,
        notify = function()
          return true
        end,
        is_closing = function()
          return false
        end,
        terminate = function() end,
      }
    end,
  }))
end

---@param text string
---@return table
local function insert(text)
  local start = { line = 0, character = 0 }
  return { { range = { start = start, ['end'] = start }, newText = text } }
end

describe('file operations', function()
  local folder, confirm, path

  before_each(function()
    support.reset()
    folder, confirm, path = support.folder(), vim.fn.confirm, vim.env.PATH
    vim.fn.confirm = function()
      return 1
    end
    support.write(folder .. '/one.lua', 'return 1')
    vim.cmd.edit(folder .. '/one.lua')
  end)

  after_each(function()
    vim.fn.confirm, vim.env.PATH = confirm, path
    for _, client in ipairs(vim.lsp.get_clients()) do
      client:stop(true)
    end
    vim.cmd('silent! %bwipeout!')
  end)

  it('renames with an argument', function()
    vim.cmd('RenameFile two words.lua')
    assert.equal(folder .. '/two words.lua', vim.api.nvim_buf_get_name(0))
    assert.equal('return 1', read(folder .. '/two words.lua'))
    assert.is_nil(vim.uv.fs_stat(folder .. '/one.lua'))
  end)

  it('creates, duplicates and moves with an argument', function()
    vim.cmd('DuplicateFile copy.lua')
    assert.equal('return 1', read(folder .. '/copy.lua'))
    vim.cmd('CreateNewFile sub/new.lua')
    assert.equal(folder .. '/sub/new.lua', vim.api.nvim_buf_get_name(0))
    vim.cmd('MoveToFolderInCwd ' .. folder .. '/other')
    assert.equal(folder .. '/other/new.lua', vim.api.nvim_buf_get_name(0))
  end)

  it('moves lines with an argument', function()
    vim.cmd('1MoveSelectionToNewFile part.lua')
    assert.equal('return 1', read(folder .. '/part.lua'))
  end)

  it('completes from the folder of the file', function()
    vim.fn.mkdir(folder .. '/once')
    support.write(folder .. '/.one', '')
    assert.same(
      { 'once/', 'one.lua' },
      vim.fn.getcompletion('RenameFile on', 'cmdline')
    )
    assert.same(
      { folder .. '/once/' },
      vim.fn.getcompletion('MoveToFolderInCwd ' .. folder .. '/on', 'cmdline')
    )
  end)

  it('reports a missing trash-put', function()
    vim.env.PATH = folder
    vim.cmd('TrashFile')
    assert.is_true(support.noticed('trash-put is not installed'))
    assert.equal('return 1', read(folder .. '/one.lua'))
  end)

  it('reports a missing file manager', function()
    local open = vim.ui.open
    vim.ui.open = function()
      return nil, 'no handler'
    end
    vim.env.PATH = folder
    local ok = pcall(vim.cmd, 'ShowInSystemExplorer')
    vim.ui.open = open
    assert.is_true(ok)
    assert.is_true(support.noticed('no handler'))
  end)

  it('saves only files that had no unsaved changes', function()
    local clean, dirty = folder .. '/clean.lua', folder .. '/dirty.lua'
    support.write(clean, 'clean')
    support.write(dirty, 'dirty')
    vim.cmd.edit(dirty)
    vim.api.nvim_buf_set_lines(0, 1, 1, false, { 'mine' })
    vim.o.hidden = true
    vim.cmd.edit(folder .. '/one.lua')
    server(function()
      return {
        [vim.uri.from_fname(clean)] = insert('new '),
        [vim.uri.from_fname(dirty)] = insert('new '),
      }
    end)
    support.answers = { 'Save' }
    vim.cmd('RenameFile two.lua')
    support.eventually(function()
      return read(clean) == 'new clean'
    end, 'saved file')
    assert.equal('dirty', read(dirty))
    assert.is_true(vim.bo[vim.fn.bufnr(dirty)].modified)
    assert.is_true(support.noticed('earlier unsaved changes'))
  end)

  it('leaves files unsaved when asked to', function()
    local clean = folder .. '/clean.lua'
    support.write(clean, 'clean')
    server(function()
      return { [vim.uri.from_fname(clean)] = insert('new ') }
    end)
    support.answers = { 'Leave' }
    vim.cmd('RenameFile two.lua')
    support.eventually(function()
      return #support.questions == 1
    end, 'question')
    assert.equal('clean', read(clean))
  end)
end)

describe('packages', function()
  it('have health checks and current help tags', function()
    for _, name in ipairs({ 'agent', 'file-operations' }) do
      require(name .. '.config').setup()
      vim.cmd('checkhealth ' .. name)
      local report = ''
      support.eventually(function()
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        report = table.concat(lines, '\n')
        return report:find('setup() ', 1, true)
      end, 'health report')
      assert.is_nil(report:find('Failed to run healthcheck', 1, true))
      assert.is_truthy(report:find('setup() ran', 1, true))
      vim.cmd('bwipeout!')

      local help =
        vim.api.nvim_get_runtime_file('doc/' .. name .. '.txt', false)[1]
      local copy = support.folder()
      vim.uv.fs_copyfile(help, copy .. '/' .. name .. '.txt')
      vim.cmd.helptags(copy)
      assert.equal(read(copy .. '/tags'), read(vim.fs.dirname(help) .. '/tags'))
    end
  end)
end)
