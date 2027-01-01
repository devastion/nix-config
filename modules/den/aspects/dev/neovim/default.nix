{ lib, ... }:
{
  dev.neovim = {
    treesitterParsers = [
      "comment"
      "git_rebase"
      "gitcommit"
      "printf"
      "readline"
      "regex"
    ];
    persist.home = [
      ".local/share/nvim"
      ".local/state/nvim"
    ];
    backupExcludes.home = [
      ".local/share/nvim/mini.files/trash"
      ".local/share/nvim/yank*"
      ".local/state/nvim/shada"
      ".local/state/nvim/undo"
      ".local/state/nvim/sessions"
      ".local/state/nvim/swap"
      ".local/state/nvim/yank*"
    ];

    homeManager =
      {
        config,
        host,
        pkgs,
        treesitterParsers,
        ...
      }:
      let
        neovimSymbols =
          pkgs.runCommand "neovim-symbols"
            {
              nativeBuildInputs = [ pkgs.jq ];
              env.LC_ALL = "C.UTF-8";
              meta = {
                description = "Lists of Nerd Font icons, emoji, gitmoji and Unicode characters";
                license = lib.licenses.mit;
              };
            }
            ''
              mkdir "$out"
              jq --raw-output '
                del(.METADATA) | to_entries | sort_by(.key)[] | [.value.char, .key, .value.code] | @tsv
              ' ${pkgs.nerd-font-patcher.src}/glyphnames.json |
                awk -F '\t' '{ printf "%s\t%-40s %s\n", $1, $2, $3 }' > "$out/nerd_icons"
              sed --quiet --regexp-extended '
                /skin tone/d
                s/^.*; fully-qualified +# ([^ ]+) E[0-9.]+ (.*)$/\1\t\2/p
              ' ${pkgs.unicode-emoji}/share/unicode/emoji/emoji-test.txt > "$out/emoji"
              awk -F '"' '
                /^ *emoji:/ { emoji = $2 }
                /^ *code:/ { code = $2 }
                /^ *description:/ { printf "%s\t%-28s %s\n", emoji, code, $2 }
              ' ${pkgs.vscode-extensions.seatonjiang.gitmoji-vscode}/share/vscode/extensions/seatonjiang.gitmoji-vscode/out/data/gitmoji.js > "$out/gitmoji"
              awk -F ';' '
                $2 !~ /^</ && $3 !~ /^(Cc|Cs|Co)$/ {
                  printf "%c\t%-50s %s\n", strtonum("0x" $1), tolower($2), $1
                }
              ' ${pkgs.unicode-character-database}/share/unicode/UnicodeData.txt > "$out/unicode"
            '';
      in
      {
        programs.neovim = {
          enable = true;
          initLua = ''
            vim.opt.packpath:remove(vim.fn.stdpath('data') .. '/site')
            vim.opt.packpath:prepend('${dirOf (dirOf config.xdg.dataFile."nvim/site/pack/hm".source)}')
          '';
          defaultEditor = true;
          sideloadInitLua = true;
          autowrapRuntimeDeps = false;
          extraPackages = [
            pkgs.chafa
            pkgs.xxd
          ];
          plugins = [
            pkgs.vimPlugins.tokyonight-nvim
          ]
          ++
            map
              (plugin: {
                inherit plugin;
                optional = true;
              })
              (
                lib.attrValues {
                  inherit (pkgs.vimPlugins)
                    SchemaStore-nvim
                    blink-cmp
                    conform-nvim
                    csvview-nvim
                    diffview-plus-nvim
                    flash-nvim
                    friendly-snippets
                    fzf-lua
                    gitsigns-nvim
                    grug-far-nvim
                    lazydev-nvim
                    live-preview-nvim
                    lualine-nvim
                    mini-nvim
                    neogen
                    neotest
                    neotest-bash
                    neotest-busted
                    neotest-jest
                    neotest-python
                    neotest-vitest
                    nvim-dap
                    nvim-dap-view
                    nvim-highlight-colors
                    nvim-lint
                    nvim-nio
                    nvim-surround
                    nvim-surround-wk
                    nvim-treesitter-context
                    nvim-treesitter-endwise
                    nvim-treesitter-textobjects
                    nvim-ts-autotag
                    plenary-nvim
                    quicker-nvim
                    refactoring-nvim
                    render-markdown-nvim
                    symbol-usage-nvim
                    vim-gnupg
                    vim-wordmotion
                    which-key-nvim
                    yazi-nvim
                    ;
                  nvim-treesitter = pkgs.vimPlugins.nvim-treesitter.withPlugins (
                    parsers: map (name: parsers.${name}) (lib.unique (lib.sort lib.lessThan treesitterParsers))
                  );
                }
              );
          extraWrapperArgs = [
            "--set-default"
            "NVIM_TSDK"
            "${pkgs.typescript_5}/lib/node_modules/typescript/lib"
            "--set-default"
            "NVIM_SYMBOLS"
            "${neovimSymbols}"
          ];
        };
        home.sessionVariables.MANPAGER = "nvim +Man!";
        xdg.configFile.nvim.source =
          if host.checkout == null then
            ./_files
          else
            config.lib.file.mkOutOfStoreSymlink "${host.checkout}/modules/den/aspects/dev/neovim/_files";
      };
  };
}
