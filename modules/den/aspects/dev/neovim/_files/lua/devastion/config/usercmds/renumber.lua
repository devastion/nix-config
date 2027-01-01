local util = require('devastion.utils')

---@param line string
---@param from integer
---@param step integer
---@return string
local function renumber(line, from, step)
  return (
    line:gsub('()(%-?)%f[%w](%d+)%f[%W]()', function(start, sign, digits, stop)
      local first = start + #sign
      local decimal = line:find('^%.%d', stop)
        or first > 2 and line:find('^%d%.', first - 2)
      if decimal or #digits > 15 then return end
      local operator = sign ~= ''
        and line:sub(start - 1, start - 1):find('[%w_]')
      local number = tonumber(operator and digits or sign .. digits)
      if number <= from then return end
      local new = number + step
      local width = digits:find('^0') and #digits or 1
      return (operator and '-' or '')
        .. (new < 0 and '-' or '')
        .. ('%0' .. width .. 'd'):format(math.abs(new))
    end)
  )
end

vim.api.nvim_create_user_command('Renumber', function(args)
  local from, step = tonumber(args.fargs[1]), tonumber(args.fargs[2] or 1)
  if not from or not step then
    vim.notify('Usage: Renumber {from} [step]', vim.log.levels.ERROR)
    return
  end
  util.replace_lines(args, function(lines)
    return vim.tbl_map(function(line)
      return renumber(line, from, step)
    end, lines)
  end)
end, {
  nargs = '+',
  range = '%',
  desc = 'Add step (default 1) to every number greater than from',
})
