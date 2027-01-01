{ shell, ... }:
let
  files = "fd --type f --hidden --exclude .git";
in
{
  shell.fzf = {
    includes = [
      shell.text
      shell.navigation
    ];

    persist.home = [ ".local/state/fzf" ];
    backupExcludes.home = [ ".local/state/fzf/history*" ];

    homeManager =
      {
        config,
        pkgs,
        user,
        ...
      }:
      {
        home.sessionVariables.FZF_DEFAULT_OPTS_FILE = "${config.xdg.configHome}/fzf/colors";
        xdg.configFile."fzf/colors".source = pkgs.runCommandLocal "fzf-colors" { } ''
          grep -o -- '--color=[^ ]*' \
            ${pkgs.vimPlugins.tokyonight-nvim}/extras/fzf/${user.theme}.sh > $out
        '';
        xdg.stateFile."fzf/.keep".text = "";

        programs.fzf = {
          enable = true;
          defaultCommand = files;
          historyWidget.options = [
            "--preview='printf %s {2..}'"
            "--preview-window=hidden,down:3:wrap"
            "--header='Ctrl-Y: copy  ?: full command'"
            "--bind='ctrl-y:execute-silent(printf %s {2..} | pbcopy)+abort'"
          ];
          fileWidget = {
            command = files;
            options = [
              "--scheme=path"
              "--preview='${pkgs.zsh}/bin/zsh -f ${./zsh/_files/scripts/fzf-preview.zsh} file {}'"
              "--header='Alt-E: edit  Ctrl-Y: copy  Tab: select  ?: preview'"
              "--bind='alt-e:become(\${EDITOR:-vi} -- {+})'"
              "--bind='ctrl-y:execute-silent(cat {+f} | pbcopy)'"
            ];
          };
          changeDirWidget = {
            command = "fd --type d --hidden --exclude .git";
            options = [
              "--scheme=path"
              "--header='Enter: cd  Alt-J/K: preview scroll  ?: preview'"
              "--preview='eza --tree --level=2 --color=always --icons=auto -- {}'"
            ];
          };
          defaultOptions = [
            "--tmux=80%,70%"
            "--header-first"
            "--highlight-line"
            "--history=${config.xdg.stateHome}/fzf/history"
            "--layout=reverse"
            "--border=rounded"
            "--info=inline"
            "--cycle"
            "--scroll-off=3"
            "--marker='+ '"
            "--margin=0,1,0,1"
            "--bind=ctrl-a:beginning-of-line"
            "--bind=ctrl-e:end-of-line"
            "--bind=alt-b:backward-word"
            "--bind=alt-f:forward-word"
            "--bind=ctrl-w:backward-kill-word"
            "--bind=alt-d:kill-word"
            "--bind=ctrl-n:down"
            "--bind=ctrl-p:up"
            "--bind=ctrl-j:down"
            "--bind=ctrl-k:up"
            "--bind=ctrl-d:half-page-down"
            "--bind=ctrl-u:half-page-up"
            "--bind=tab:toggle+down"
            "--bind=shift-tab:toggle+up"
            "--bind=ctrl-l:clear-query"
            "--bind=ctrl-up:previous-history"
            "--bind=ctrl-down:next-history"
            "--bind=ctrl-x:jump"
            "--bind=alt-j:preview-down"
            "--bind=alt-k:preview-up"
            "--bind=ctrl-f:preview-half-page-down"
            "--bind=ctrl-b:preview-half-page-up"
            "--bind=?:toggle-preview"
            "--bind=f1:toggle-preview"
            "--bind=f2:toggle-preview-wrap"
            "--preview-window=hidden,right:60%,border-left"
          ];
        };
      };
  };
}
