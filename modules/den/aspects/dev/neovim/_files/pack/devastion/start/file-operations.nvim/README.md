# file-operations.nvim

Creates, renames, moves, duplicates and trashes the current file from Neovim. Language servers are told about each change, so they can update imports. The commands and `<leader>F` keys load the plugin on first use.

Needs Neovim 0.13, and `trash-put` from [trash-cli](https://github.com/andreafrancia/trash-cli) for `:TrashFile`.

## Setup

```lua
require('file-operations.config').setup({
  is_secret = function(buf)
    local path = vim.api.nvim_buf_get_name(buf)
    return vim.fs.basename(path):find('^%.env') ~= nil
  end,
})
```

| Option           | Called with                        | Purpose                                                                                                                                                                                   |
| ---------------- | ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `is_secret`      | a buffer number                    | Return `true` to ask before lines are moved to a new file, to make that file readable only by you, and to keep language servers detached after a rename. By default, everything is secret |
| `on_secret_copy` | the buffer that `:DiffSaved` fills | Runs before the saved text of a secret file is read into it, for example to keep it out of the clipboard                                                                                  |

## Commands

Commands that need a path ask for it, or take it as an argument, as in `:RenameFile new.lua`. When a language server updates other files, such as imports, you can save them at once.

`:help file-operations` has the details, and `:checkhealth file-operations` checks the setup.

| Command                   | Key          | Does                                                          |
| ------------------------- | ------------ | ------------------------------------------------------------- |
| `:CreateNewFile`          | `<leader>Fn` | Creates a file, relative to the folder of the current one     |
| `:CreateNewFileInFolder`  | `<leader>FN` | Creates a file, relative to the working directory             |
| `:DuplicateFile`          | `<leader>Fd` | Copies the saved file                                         |
| `:RenameFile`             | `<leader>Fr` | Renames the file                                              |
| `:MoveToFolderInCwd`      | `<leader>Fm` | Moves the file to a folder, relative to the working directory |
| `:MoveAndRenameFile`      | `<leader>FM` | Moves the file to a new path                                  |
| `:TrashFile`              | `<leader>FD` | Moves the file to the trash                                   |
| `:ChmodX`                 | `<leader>Fx` | Makes the file executable                                     |
| `:ShowInSystemExplorer`   | `<leader>Fe` | Shows the file in the file manager                            |
| `:DiffSaved`              | `<leader>Fv` | Compares the buffer with the saved file                       |
| `:MoveSelectionToNewFile` | `<leader>Fs` | Moves the selected lines to a new file, in Visual mode        |
