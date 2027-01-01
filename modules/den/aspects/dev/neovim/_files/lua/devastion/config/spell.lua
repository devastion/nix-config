local words = vim.fn.stdpath('config') .. '/spell/en.utf-8.add'

---@param output string
local function compile(output)
  vim.cmd.mkspell({
    args = { output, words },
    bang = true,
    mods = { silent = true },
  })
end

if vim.fn.filewritable(words) == 1 then
  vim.o.spellfile = words
  local compiled = words .. '.spl'
  if vim.fn.getftime(compiled) < vim.fn.getftime(words) then
    compile(compiled)
  end
else
  local folder = vim.fn.stdpath('data') .. '/site/spell'
  vim.fn.mkdir(folder, 'p')
  compile(folder .. '/shared.utf-8.spl')
  vim.o.spelllang = 'en,shared'
end
