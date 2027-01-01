# agent.nvim

Runs AI command-line tools (`agy`, `claude`, `codex` and `pi`) in a floating terminal and sends them files, selections, diagnostics and prompts from Neovim. `:Agent` and the `<leader>a` keys load the plugin on first use.

Needs Neovim 0.13.

## Setup

```lua
require('agent.config').setup({
  is_secret = function(source)
    local path = type(source) == 'string' and source
      or vim.api.nvim_buf_get_name(source)
    return vim.fs.basename(path):find('^%.env') ~= nil
  end,
})
```

`require('agent').setup` is the same function, but it loads the whole plugin.

| Option      | Called with                   | Purpose                                                                                                                           |
| ----------- | ----------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| `is_secret` | a buffer number or path       | Return `true` to ask before the content is sent, and to hide it in the draft. By default, everything is secret                    |
| `on_reveal` | the draft's buffer            | Runs when you reveal secret text in the draft, for example to keep it out of the clipboard                                        |
| `on_open`   | a name and a `close` function | Runs before a window opens, and has to close the other ones. By default, it closes the plugin's own windows                       |
| `prompts`   |                               | Prompts to add or replace by name. `false` removes one. They can use `{this}`, `{file}`, `{file_diagnostics}` and `{qflist}`      |
| `layout`    |                               | `float` (default) or `right`, a split beside your code                                                                            |
| `size`      |                               | Share of the screen for each layout, such as `{ right = 0.35 }`                                                                   |
| `tools`     |                               | Tools to add or replace by name. `false` removes one. Each key must equal the tool's `name`. `lua/agent/tools.lua` has the fields |

## Use

Text goes to the session of the project you send it from. If only other projects have one, you choose one or start a new agent. Text sent while an agent starts is pasted once it is ready.

| Key           | Does                                                             |
| ------------- | ---------------------------------------------------------------- |
| `<C-.>`       | Shows or hides the agent                                         |
| `<leader>a\|` | Switches between the float and the split                         |
| `<leader>as…` | Selects, starts, resumes, labels and closes sessions             |
| `<leader>a…`  | Sends files, diagnostics, prompts, the quickfix list and context |

`:help agent` lists every command and key. `:checkhealth agent` checks the setup.
