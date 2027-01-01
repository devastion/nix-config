local util = require('devastion.utils')

---@class devastion.increment.Target
---@field first integer
---@field last integer
---@field step fun(amount: integer): string, integer

local opposite = {
  ['true'] = 'false',
  ['false'] = 'true',
  True = 'False',
  False = 'True',
  TRUE = 'FALSE',
  FALSE = 'TRUE',
}

---@param year integer
---@param month integer
---@param day integer
---@return string?
local function date(year, month, day)
  local time = os.time({ year = year, month = month, day = day, hour = 12 })
  return time and os.date('%Y-%m-%d', time) --[[@as string]]
end

---@param text string
---@param offset integer
---@param amount integer
---@return string
---@return integer
local function step_date(text, offset, amount)
  local year, month, day = text:match('(%d+)-(%d+)-(%d+)')
  year, month, day = tonumber(year), tonumber(month), tonumber(day)
  local on_year = offset >= 0 and offset < 4
  local on_month = offset == 5 or offset == 6
  if not (on_year or on_month) then
    return date(year, month, day + amount) or text, #text
  end
  if on_year then
    year = year + amount
  else
    month = month + amount
  end
  local month_end = date(year, month + 1, 0)
  if not month_end then return text, on_year and 4 or 7 end
  day = math.min(day, tonumber(month_end:sub(-2)))
  return month_end:sub(1, 8) .. ('%02d'):format(day), on_year and 4 or 7
end

---@return devastion.increment.Target?
local function find_target()
  local line, col = vim.api.nvim_get_current_line(), vim.fn.col('.')
  for first, stop in line:gmatch('()0[xX]%x+()') do
    if first <= col and col < stop then return end
  end
  local target ---@type devastion.increment.Target?
  for first, word, stop in line:gmatch('()%f[%w_]([TtFf]%a+)%f[^%w_]()') do
    if stop > col and opposite[word] then
      target = {
        first = first,
        last = stop - 1,
        step = function(amount)
          local new = amount % 2 == 0 and word or opposite[word]
          return new, #new
        end,
      }
      break
    end
  end
  for first, text, stop in line:gmatch('()%f[%d](%d%d%d%d%-%d%d%-%d%d)%f[%D]()') do
    if target and target.first < first then break end
    local year, month, day = text:match('(%d+)-(%d+)-(%d+)')
    if stop > col and date(year, month, day) == text then
      target = {
        first = first,
        last = stop - 1,
        step = function(amount)
          return step_date(text, col - first, amount)
        end,
      }
      break
    end
  end
  local digit = line:find('%d', col)
  if target and digit and digit < target.first then return end
  return target
end

---@return boolean
local function after_hyphen()
  local line = vim.api.nvim_get_current_line()
  local digit = line:find('%d', vim.fn.col('.'))
  local before = digit and line:sub(1, digit):gsub('%d+$', '') or ''
  return before:find('[%w_]%-$') ~= nil
end

---@param amount integer
local function change(amount)
  local target = find_target()
  if not target then return end
  local row = vim.fn.line('.')
  local text, stop = target.step(amount)
  vim.api.nvim_buf_set_text(
    0,
    row - 1,
    target.first - 1,
    row - 1,
    target.last,
    { text }
  )
  vim.api.nvim_win_set_cursor(0, { row, target.first + stop - 2 })
end

for key, item in pairs({
  ['<C-a>'] = { 1, 'Increment or toggle' },
  ['<C-x>'] = { -1, 'Decrement or toggle' },
}) do
  util.map('n', key, function()
    if not vim.bo.modifiable or not find_target() then
      vim.bo.nrformats = after_hyphen() and 'bin,hex,unsigned' or 'bin,hex'
      return key
    end
    local count = vim.v.count1
    vim.o.operatorfunc = function()
      if vim.v.count > 0 then count = vim.v.count end
      change(item[1] * count)
    end
    return 'g@l'
  end, item[2], { expr = true })
end
