---@class devastion.repair.Rule
---@field parser string
---@field sign string
---@field can_end fun(line: string): boolean
---@field starts_item fun(line: string, bracket: string?): boolean

---@type devastion.repair.Rule
local json = {
  parser = 'json',
  sign = ',',
  can_end = function(line)
    return line:find('["%]}%w]%s*$') ~= nil and not line:find('/[/*]')
  end,
  starts_item = function(line)
    return line:find('^%s*["{%[%-%d]') ~= nil
      or vim.list_contains({ 'true', 'false', 'null' }, line:match('^%s*(%a+)'))
  end,
}

---@param line string
---@param keywords string[]
---@return boolean
local function starts_name(line, keywords)
  local name = line:match('^%s*([%a_$][%w_$]*)')
  return name ~= nil and not vim.list_contains(keywords, name)
end

local lua_keywords = vim.split(
  'and do else elseif end for if in local or repeat return then until while',
  ' '
)
local script_keywords =
  vim.split('as case catch else finally in instanceof of satisfies', ' ')

---@param parser string
---@return devastion.repair.Rule
local function script(parser)
  return {
    parser = parser,
    sign = ',',
    can_end = function(line)
      return line:find('["\'`%]}%)%w_$]%s*$') ~= nil and not line:find('/[/*]')
    end,
    starts_item = function(line, bracket)
      if line:find('^%s*%.%.%.') or line:find('^%s*["\'%[]') then
        return true
      end
      if bracket ~= '{' then
        return line:find('^%s*[`{%(%d]') ~= nil
          or starts_name(line, script_keywords)
      end
      return line:find('^%s*[%w_$]+%??%s*[:,]') ~= nil
        or line:find('^%s*[%w_$]+%s*$') ~= nil
        or line:find('^%s*type%s+[%w_$]+%s*,?%s*$') ~= nil
        or line:find('^%s*[%w_$ *]+%(.*{%s*$') ~= nil
    end,
  }
end

local python_keywords = vim.split('and else for if in is not or', ' ')

---@type table<string, devastion.repair.Rule>
local rules = {
  javascript = script('javascript'),
  javascriptreact = script('javascript'),
  json = json,
  jsonc = json,
  lua = {
    parser = 'lua',
    sign = ',',
    can_end = function(line)
      return line:find('["\'%]}%)%w_]%s*$') ~= nil and not line:find('%-%-')
    end,
    starts_item = function(line, bracket)
      if line:find('^%s*["\'{%[%d]') or line:find('^%s*function%f[%W]') then
        return true
      end
      if line:find('=') then
        return bracket == '{' and line:find('^%s*[%a_][%w_]*%s*=%f[^=]') ~= nil
      end
      return starts_name(line, lua_keywords)
    end,
  },
  nix = {
    parser = 'nix',
    sign = ';',
    can_end = function(line)
      return line:find('%S') ~= nil
        and not line:find('[;{%[(=,:]%s*$')
        and not line:find('#')
        and not line:find('^%s*in%s*$')
    end,
    starts_item = function(line)
      return line:find('^%s*[%w_][%w_\'%-%."]*%s*=[^=]') ~= nil
        or line:find('^%s*[%w_][%w_\'%-%."]*%s*=$') ~= nil
        or line:find('^%s*inherit%f[%W]') ~= nil
        or line:find('^%s*}') ~= nil
        or line:find('^%s*in%f[%W]') ~= nil
    end,
  },
  python = {
    parser = 'python',
    sign = ',',
    can_end = function(line)
      return line:find('["\'%]}%)%w_]%s*$') ~= nil and not line:find('#')
    end,
    starts_item = function(line)
      return line:find('^%s*["\'{%[%(%d*-]') ~= nil
        or starts_name(line, python_keywords)
    end,
  },
  toml = {
    parser = 'toml',
    sign = ',',
    can_end = function(line)
      return line:find('["\'%]}%w]%s*$') ~= nil and not line:find('#')
    end,
    starts_item = function(line)
      return line:find('^%s*["\'{%[%d+-]') ~= nil
        or vim.list_contains({ 'true', 'false' }, line:match('^%s*(%a+)'))
    end,
  },
  typescript = script('typescript'),
  typescriptreact = script('tsx'),
}

local time_limit = 200 * 1000 * 1000

local closing = { ['('] = ')', ['['] = ']', ['{'] = '}', ['${'] = '}' }

---@param node TSNode
---@param errors Range4[]
local function collect_errors(node, errors)
  if not node:has_error() then return end
  if node:type() == 'ERROR' or node:missing() then
    errors[#errors + 1] = { node:range() }
  end
  for child in node:iter_children() do
    collect_errors(child, errors)
  end
end

---@param root TSNode
---@return table<integer, string> brackets innermost open bracket at the end of each line that has a token
local function open_brackets(root)
  local brackets, open = {}, {} ---@type table<integer, string>, string[]
  local function visit(node)
    if node:child_count() > 0 then
      for child in node:iter_children() do
        visit(child)
      end
      return
    end
    if node:missing() then return end
    local kind = node:type()
    if closing[kind] then
      open[#open + 1] = kind
    elseif closing[open[#open]] == kind then
      open[#open] = nil
    end
    brackets[node:end_() + 1] = open[#open]
  end
  visit(root)
  return brackets
end

---@param lines string[]
---@param rule devastion.repair.Rule
---@return TSNode
---@return Range4[]
local function parse(lines, rule)
  local text = table.concat(lines, '\n')
  local tree = vim.treesitter.get_string_parser(text, rule.parser):parse()[1]
  local errors = {} ---@type Range4[]
  collect_errors(tree:root(), errors)
  return tree:root(), errors
end

---@param lines string[]
---@param rule devastion.repair.Rule
---@param root TSNode
---@param errors Range4[]
---@return integer[]
local function find_candidates(lines, rule, root, errors)
  local brackets = open_brackets(root)
  local candidates, previous = {}, nil ---@type integer[], integer?
  for index, line in ipairs(lines) do
    if line:find('%S') then
      if
        previous
        and (rule.sign ~= ',' or brackets[previous])
        and rule.can_end(lines[previous])
        and rule.starts_item(line, brackets[previous])
        and vim.iter(errors):any(function(range)
          return range[1] < index and range[3] + 1 >= previous
        end)
      then
        candidates[#candidates + 1] = previous
      end
      previous = index
    end
  end
  return candidates
end

---@param lines string[]
---@param rule devastion.repair.Rule
---@return integer[] signed lines that need the sign for the text to parse, empty when that is not enough or takes too long
local function solve(lines, rule)
  lines = vim.deepcopy(lines)
  local signed = {} ---@type table<integer, true>
  local deadline = vim.uv.hrtime() + time_limit
  local root, errors = parse(lines, rule)

  ---@param index integer
  ---@param on boolean
  local function sign(index, on)
    lines[index] = on and lines[index] .. rule.sign
      or lines[index]:sub(1, -#rule.sign - 1)
    signed[index] = on or nil
  end

  while #errors > 0 do
    local before = #errors
    local candidates = find_candidates(lines, rule, root, errors)
    if #candidates == 0 or #candidates > 32 then return {} end
    for _, index in ipairs(candidates) do
      if vim.uv.hrtime() > deadline then return {} end
      sign(index, true)
      local _, left = parse(lines, rule)
      if #left < #errors then
        errors = left
      else
        sign(index, false)
      end
    end
    if #errors == before then
      for _, index in ipairs(candidates) do
        sign(index, true)
      end
      _, errors = parse(lines, rule)
      if #errors >= before then return {} end
      for _, index in ipairs(candidates) do
        if vim.uv.hrtime() > deadline then return {} end
        sign(index, false)
        local _, left = parse(lines, rule)
        if #left > #errors then
          sign(index, true)
        else
          errors = left
        end
      end
    end
    root, errors = parse(lines, rule)
  end
  return vim.tbl_keys(signed)
end

---@param buf integer
local function run(buf)
  local rule = rules[vim.bo[buf].filetype]
  if not rule then return end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  for _, index in ipairs(solve(lines, rule)) do
    local row, column = index - 1, #lines[index]
    vim.api.nvim_buf_set_text(buf, row, column, row, column, { rule.sign })
  end
end

vim.api.nvim_create_user_command('Repair', function()
  run(vim.api.nvim_get_current_buf())
end, { desc = 'Add missing commas and semicolons' })
