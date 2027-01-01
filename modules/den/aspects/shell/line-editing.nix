{
  shell.line-editing.homeManager =
    {
      config,
      lib,
      user,
      ...
    }:
    {
      home.sessionVariables.EDITRC = "${config.xdg.configHome}/editline/editrc";
      xdg.configFile."editline/editrc".text = ''
        ${lib.optionalString user.viMode "bind -v\n"}edit on
        bind "^A" ed-move-to-beg
        bind "^E" ed-move-to-end
        bind "^K" ed-kill-line
        bind "^L" ed-clear-screen
        bind "^N" ed-next-history
        bind "^P" ed-prev-history
        bind "^R" em-inc-search-prev
        bind "^U" em-kill-line
        bind "^W" ed-delete-prev-word
      ''
      + lib.optionalString user.viMode ''
        bind "^[" vi-command-mode
      '';

      programs.readline = {
        enable = true;

        variables = {
          bell-style = "none";
          history-size = config.programs.bash.historySize;

          colored-stats = true;
          colored-completion-prefix = true;
          completion-ignore-case = true;
          completion-map-case = true;
          completion-query-items = 200;
          show-all-if-ambiguous = true;
          show-all-if-unmodified = true;

          history-preserve-point = true;
          keyseq-timeout = 50;
          skip-completed-text = true;
          mark-symlinked-directories = true;
          revert-all-at-newline = true;
        }
        // lib.optionalAttrs user.viMode {
          editing-mode = "vi";
          show-mode-in-prompt = true;
          vi-ins-mode-string = ''\1\e[6 q\2'';
          vi-cmd-mode-string = ''\1\e[2 q\2'';
        };

        bindings = {
          "\\C-l" = "clear-screen";
          "\\C-i" = "complete";
          "\\C-r" = "reverse-search-history";
          "\\C-s" = "forward-search-history";
          "\\C-u" = "unix-line-discard";
          "\\C-k" = "kill-line";
          "\\C-w" = "unix-word-rubout";
          "\\C-x\\C-e" = "edit-and-execute-command";
          "\\e[A" = "history-search-backward";
          "\\e[B" = "history-search-forward";
          "\\e[Z" = "menu-complete-backward";
        };
      };
    };
}
