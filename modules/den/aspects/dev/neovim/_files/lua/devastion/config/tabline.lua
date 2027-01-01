local tabline = {}

---@return string
function tabline.render()
  local tabs, current = {}, vim.api.nvim_get_current_tabpage()
  for index, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))
    local name = vim.t[tab].tabname
      or vim.fs.basename(vim.api.nvim_buf_get_name(buf))
    if name == '' then name = '[No Name]' end
    tabs[index] = ('%%#%s#%%%dT %s '):format(
      tab == current and 'TabLineSel' or 'TabLine',
      index,
      (name:gsub('%%', '%%%%'))
    )
  end
  return table.concat(tabs) .. '%T%#TabLineFill#'
end

vim.o.tabline = "%!v:lua.require'devastion.config.tabline'.render()"

require('devastion.utils').map('n', '<leader><Tab>r', function()
  local tab = vim.api.nvim_get_current_tabpage()
  vim.ui.input(
    { prompt = 'Tab name: ', default = vim.t[tab].tabname },
    function(name)
      if not name then return end
      vim.t[tab].tabname = name ~= '' and name or nil
      vim.cmd.redrawtabline()
    end
  )
end, 'Rename tab')

return tabline
