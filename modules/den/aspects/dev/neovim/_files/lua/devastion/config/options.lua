local o = vim.o

vim.g.loaded_netrwPlugin = 1
vim.g.markdown_recommended_style = 0

o.number = true
o.relativenumber = true
o.cursorline = true
o.signcolumn = 'yes'
o.showmode = false
o.laststatus = 3
o.winborder = 'rounded'
o.pumheight = 15
o.scrolloff = 8
o.sidescrolloff = 8
o.list = true
o.listchars = 'nbsp:␣,tab:» ,trail:·'
o.fillchars = 'eob: '
o.wrap = false
o.breakindent = true
o.linebreak = true
o.showbreak = '↪ '
o.smoothscroll = true
o.foldtext = ''
o.foldlevel = 99
o.splitright = true
o.splitbelow = true
o.splitkeep = 'screen'
o.tabclose = 'uselast'

o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = -1
o.virtualedit = 'block'
o.ignorecase = true
o.smartcase = true
o.inccommand = 'split'
o.spelloptions = 'camel'
o.spellcapcheck = ''
o.clipboard = 'unnamedplus'
o.undofile = true
o.confirm = true
o.exrc = not vim.env.NVIM_SECRET
o.timeoutlen = 400
o.updatetime = 250
o.sessionoptions = 'buffers,curdir,folds,tabpages,winsize'

if vim.env.SSH_CONNECTION and not vim.env.TMUX then
  local osc52 = require('vim.ui.clipboard.osc52')
  local function paste()
    return { vim.fn.getreg('', 1, true), vim.fn.getregtype('') }
  end
  vim.g.clipboard = {
    name = 'OSC 52 (copy)',
    copy = { ['+'] = osc52.copy('+'), ['*'] = osc52.copy('*') },
    paste = { ['+'] = paste, ['*'] = paste },
  }
end

require('vim._core.ui2').enable()
