vim.opt_local.iskeyword:append('-')

---@param name string
---@return function
local function textobject(name)
  return function(...)
    return require('mini.ai').gen_spec.treesitter({
      a = ('@%s.outer'):format(name),
      i = ('@%s.inner'):format(name),
    })(...)
  end
end
vim.b.miniai_config = {
  custom_textobjects = {
    C = textobject('codeblock'),
    h = textobject('section'),
  },
}
