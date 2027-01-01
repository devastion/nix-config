local formats = require('agent.formats')
local tools = require('agent.tools')

local M = {}

function M.line_region(first, last, buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local count = vim.api.nvim_buf_line_count(buf)
  if
    type(first) ~= 'number'
    or type(last) ~= 'number'
    or first % 1 ~= 0
    or last % 1 ~= 0
    or first < 1
    or last < first
    or last > count
  then
    return nil
  end
  return {
    buf = buf,
    from = { buf, first, 1, 0 },
    to = { buf, last, 1, 0 },
    type = 'V',
  }
end

function M.quickfix(items)
  local entries, sources, invalid = formats.quickfix(items)
  if invalid then return nil, 'invalid quickfix source' end
  if #entries == 0 then return nil, 'quickfix list is empty' end
  return {
    sources = sources,
    description = formats.count(#entries, 'quickfix item'),
    format = function(cwd, tool)
      return formats.quickfix_text(entries, cwd, tool)
    end,
  }
end

function M.quickfix_unchanged(list)
  local latest = vim.fn.getqflist({ id = 0, changedtick = 0 })
  return latest.id == list.id and latest.changedtick == list.changedtick
end

local selection_namespace

function M.draft(kind, opts, buf)
  local item
  if kind == 'quickfix' then
    local list = vim.fn.getqflist({ id = 0, changedtick = 0, items = 0 })
    local err
    item, err = M.quickfix(list.items)
    list.items = nil
    if not item then return nil, err end
    item.title = item.description
    item.valid = function()
      if not M.quickfix_unchanged(list) then return 'quickfix list changed' end
    end
    item.recapture = function()
      if vim.fn.getqflist({ id = 0 }).id ~= list.id then
        return nil,
          'original quickfix list is no longer active; stage a new item'
      end
      return M.draft(kind, {})
    end
  else
    buf = buf or vim.api.nvim_get_current_buf()
    if not vim.api.nvim_buf_is_loaded(buf) then
      return nil, 'source buffer is not loaded'
    end
    local name = vim.api.nvim_buf_get_name(buf)
    local function original_buffer()
      return vim.api.nvim_buf_is_loaded(buf)
        and vim.api.nvim_buf_get_name(buf) == name
    end
    if vim.bo[buf].buftype ~= '' then
      return nil, 'use a normal buffer to capture context'
    end
    if kind == 'file' then
      if name == '' then return nil, 'current buffer has no file name' end
      if name:find('%c') then
        return nil, 'file name contains control characters'
      end
      item = {
        title = 'File reference · ' .. name,
        sources = { buf },
        path = name,
        format = function(cwd, tool)
          return tools.reference(tool, cwd, name) .. ' '
        end,
        recapture = function()
          if not original_buffer() then
            return nil, 'original file buffer changed; stage a new item'
          end
          return M.draft(kind, {}, buf)
        end,
      }
    else
      local line = vim.api.nvim_win_get_cursor(0)[1]
      local range = opts.range or { line, line }
      if type(range) ~= 'table' then return nil, 'invalid selection range' end
      local region = M.line_region(range[1], range[2], buf)
      if not region then return nil, 'invalid selection range' end
      local format, first, last = formats.region(region)
      if not format then return nil, 'invalid selection' end
      item = {
        title = ('Selection · %s L%d-%d'):format(
          name ~= '' and name or '[unnamed]',
          first,
          last
        ),
        sources = { buf },
        format = format,
        track = function()
          selection_namespace = selection_namespace
            or vim.api.nvim_create_namespace('agent.draft')
          local mark = vim.api.nvim_buf_set_extmark(
            buf,
            selection_namespace,
            first - 1,
            0,
            {
              end_row = last,
              end_col = 0,
              right_gravity = true,
              end_right_gravity = false,
              invalidate = true,
            }
          )
          item.release = function()
            if vim.api.nvim_buf_is_valid(buf) then
              vim.api.nvim_buf_del_extmark(buf, selection_namespace, mark)
            end
          end
          item.recapture = function()
            if not original_buffer() then
              return nil, 'original selection buffer changed; stage a new item'
            end
            local location = vim.api.nvim_buf_get_extmark_by_id(
              buf,
              selection_namespace,
              mark,
              { details = true }
            )
            local details = location[3]
            if
              not details
              or details.invalid
              or details.end_row <= location[1]
            then
              return nil, 'original selection range was lost; stage a new item'
            end
            return M.draft(
              kind,
              { range = { location[1] + 1, details.end_row } },
              buf
            )
          end
        end,
      }
    end
  end
  return item
end

return M
