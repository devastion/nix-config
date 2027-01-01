local util = require('devastion.utils')

local map = util.map

---@param lines string[]
---@return string
local function literal(lines)
  local escaped = vim.tbl_map(function(line)
    return (vim.fn.escape(line, '/\\'):gsub('\r', '\\r'))
  end, lines)
  return '\\V' .. table.concat(escaped, '\\n')
end

---@param keys string
---@return string
local function quoted(keys)
  return (keys:gsub('%c', '\22%0'))
end

map('n', 'gsf', function()
  local word = vim.fn.expand('<cword>')
  if word == '' then return end
  local keys = (':%%s/\\<%s\\>/'):format(quoted(literal({ word })))
  vim.api.nvim_feedkeys(keys, 'ni', true)
end, 'Replace word under cursor (file)')
map('x', 'gsf', function()
  local mode = vim.fn.mode()
  if mode == '\22' then
    util.warn('Blockwise substitution is not supported')
    return
  end
  local region =
    vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
  local keys = ('\27:%%s/%s/'):format(quoted(literal(region)))
  vim.api.nvim_feedkeys(keys, 'ni', true)
end, 'Replace selection (file)')
