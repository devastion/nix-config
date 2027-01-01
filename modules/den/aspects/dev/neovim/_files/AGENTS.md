# Neovim configuration

This folder is `~/.config/nvim`. On `macbook` it is linked straight to this checkout, so a saved edit is live in the next Neovim without a rebuild. On `ideapad` it is copied into the store and needs a deploy.

- Plugins are installed by Nix in `../default.nix`, not by a plugin manager. Adding one means adding the package there and its setup in `lua/devastion/plugins/`.
- Language servers, formatters and Tree-sitter parsers come from the `langs.*` aspects. A new `lsp/<name>.lua` needs its server in the matching aspect.
- `pack/devastion/start/` holds two plugins of my own, each with a README and help file. Keep `doc/*.txt` in step with behaviour changes. Their specs are in `pack/devastion/tests/`.
- Format with `just fmt` from the repository root (StyLua). Lint with `selene`.
