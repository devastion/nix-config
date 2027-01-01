{
  dev.tmux = {
    persist.home = [ ".local/state/tmux" ];
    backupExcludes.home = [ ".local/state/tmux/history*" ];

    homeManager =
      {
        config,
        lib,
        pkgs,
        user,
        ...
      }:
      let
        thumbsOpen = pkgs.writeShellApplication {
          name = "tmux-thumbs-open";
          text =
            let
              opener =
                if pkgs.stdenv.hostPlatform.isDarwin then "open" else lib.getExe' pkgs.xdg-utils "xdg-open";
            in
            ''
              case "$1" in
                -*) exec ${opener} "./$1" ;;
                *) exec ${opener} "$1" ;;
              esac
            '';
        };

        quote = value: "\"${lib.replaceStrings [ "\\" "\"" "$" ] [ "\\\\" "\\\"" "\\$" ] value}\"";

        colors = config.lib.stylix.colors.withHashtag;
        indicator =
          condition: color: label:
          "#{?${condition},#[fg=${color}#,bold] #{?#{E:@narrow},${builtins.substring 0 2 label},${label}}#[default],}";
        statusLeft = lib.concatStrings [
          (indicator "client_prefix" colors.base0B "PREFIX")
          (indicator "pane_in_mode" colors.base0A "COPY")
          (indicator "pane_synchronized" colors.base0E "SYNC")
          (indicator "#{e|>:#{session_attached},1}" colors.base0C "SHARED")
          (indicator "mouse" colors.base08 "MOUSE")
        ];

        multiplePanes = "#{e|>:#{window_panes},1}";

        tmux = lib.escapeShellArg (lib.getExe' config.programs.tmux.package "tmux");
        configPath = lib.escapeShellArg "${config.xdg.configHome}/tmux/tmux.conf";
        reloadCommand = "${tmux} source-file -n ${configPath} || { printf '%s\\n' 'Config validation failed; live config was not changed.'; exit 1; }; ${tmux} source-file ${configPath} && ${tmux} display-message 'Reloaded tmux config'";

        otherMarked = "#{&&:#{pane_marked_set},#{!:#{pane_marked}}}";
        binding = note: command: { inherit note command; };
        namePrompt =
          note: flags: action:
          binding note (
            "command-prompt -F ${flags} "
            + quote (
              "set @prompt-name '%%'; "
              + "if -F '##{!=:##{@prompt-name},}' { ${action} }; "
              + "set -qu -t '#{session_id}' @prompt-name"
            )
          );
        repeat = note: command: (binding note command) // { repeat = true; };
        floatScript = pkgs.writeShellApplication {
          name = "tmux-float";
          runtimeInputs = [ config.programs.tmux.package ];
          text = ''
            if [[ "''${1-}" == close ]]; then
              tmux -L float kill-session -t "=$2-$3" 2>/dev/null || true
              exit
            fi

            IFS=, read -r _ server session <<<"$TMUX"
            unset TMUX TMUX_PANE
            while IFS= read -r name; do
              kill -0 "''${name%%-*}" 2>/dev/null || tmux -L float kill-session -t "=$name"
            done < <(tmux -L float list-sessions -F '#{session_name}' 2>/dev/null)
            exec tmux -L float new-session -A -s "$server-$session" \; \
              set-option status off \; \
              set-option -s @float 1 \; \
              set-option -s copy-command pbcopy
          '';
        };
        floatingTerminal =
          key:
          binding "Toggle the floating terminal (pass through to Neovim)" "if -F '#{||:#{@is-vim},#{==:#{b:pane_current_command},nvim}}' 'send-keys ${key}' { if -F '#{@float}' detach-client { popup -E -w 80% -h 80% -T Terminal -d '#{pane_current_path}' ${lib.getExe floatScript} } }";
        foregroundFzf =
          "ps -o stat=,comm= -t '#{pane_tty}'"
          + " | grep -Eq '^[^ ]*[+][^ ]* +(.*/)?[.]?fzf(-tmux|-wrapped)?$'";
        navigate =
          key: direction: edge: flag:
          binding "Pane ${direction} (Vim and fzf aware)" (
            "if -F '#{||:#{@is-vim},#{||:#{m/ri:^(n?vim|fzf)$,#{b:pane_current_command}},#{pane_at_${edge}}}}' "
            + "'send-keys ${key}' { if-shell ${quote foregroundFzf} "
            + "'send-keys ${key}' 'select-pane -${flag}' }"
          );
        selectWithMouse =
          unit:
          binding "Select ${unit} under cursor (entering copy mode)" ''select-pane -t = \; if-shell -F "#{||:#{pane_in_mode},#{mouse_any_flag}}" { send-keys -M } { copy-mode -H ; send-keys -X select-${unit} }'';

        item = key: label: command: { inherit key label command; };
        menu =
          title: items:
          binding "${title} menu" (
            "display-menu -T ${quote " ${title} "} -x C -y C "
            + lib.concatMapStringsSep " " (
              {
                key,
                label,
                command,
              }:
              "${quote label} ${quote key} ${quote (lib.replaceStrings [ "#" ] [ "##" ] command)}"
            ) items
          );
        checked = condition: label: "#{?${condition},✓, } ${label}";

        sessionPicker = pkgs.writeShellApplication {
          name = "tmux-sessions";
          runtimeInputs = [
            config.programs.fzf.package
            config.programs.tmux.package
            config.programs.zoxide.package
            pkgs.eza
            pkgs.git
            pkgs.zsh
          ];
          text = "exec zsh -f ${../shell/zsh/_files}/scripts/tmux-sessions.zsh";
        };
        keyListCommand = "{ ${tmux} list-keys -N; ${tmux} list-keys -N -T copy-mode-vi -P 'copy-mode '; } | ${lib.getExe config.programs.fzf.package} --border=none --prompt='Keys> '";

        switchSession = binding "Switch to a session or project" "popup -E -w 80% -h 70% -T Sessions ${lib.getExe sessionPicker}";
        lastSession = binding "Switch to last session" "switch-client -l";
        lastWindow = binding "Last window" "last-window";
        newWindow = binding "New window" "new-window -c '#{pane_current_path}'";
        renameWindow =
          namePrompt "Rename window" "-p 'Rename window:' -I '#W'"
            "rename-window -t '#{session_id}:#{window_id}' -- '##{@prompt-name}'";
        findText = binding "Search panes for text" ''command-prompt -p 'Search panes:' { find-window -Z "%%" }'';
        compactStatus = binding "Toggle compact status bar" ''
          if-shell -F 1 {
            if-shell -F '#{@compact_status}' {
              set-option -u status-format
              set-option -u @compact_status
            } {
              set-option @compact_status 1
              set-option status-format[0] '#{E:@compact_format}'
            }
            set-option status on
            refresh-client -S
          }'';

        splitRight = binding "Split horizontally" "split-window -h -c '#{pane_current_path}'";
        splitDown = binding "Split vertically" "split-window -v -c '#{pane_current_path}'";

        bindings = {
          root = {
            "C-/" = floatingTerminal "C-/";
            "C-_" = floatingTerminal "C-_";
            C-h = navigate "C-h" "left" "left" "L";
            C-j = navigate "C-j" "down" "bottom" "D";
            C-k = navigate "C-k" "up" "top" "U";
            C-l = navigate "C-l" "right" "right" "R";
            S-PageUp = binding "Scroll page up (entering copy mode)" "if -F '#{alternate_on}' 'send-keys S-PageUp' 'copy-mode -u'";
            PageUp = binding "Scroll page up (entering copy mode)" "if -F '#{||:#{alternate_on},#{mouse_any_flag}}' 'send PageUp' 'copy-mode -u'";
            DoubleClick1Pane = selectWithMouse "word";
            TripleClick1Pane = selectWithMouse "line";
            F12 = binding "Enable passthrough for all clients of this session" ''set prefix None \; set key-table off \; set @remote 1 \; if -F '#{pane_in_mode}' 'send-keys -X cancel' \; refresh-client -S'';
          };
          prefix = {
            h = repeat "Previous window" "previous-window";
            l = repeat "Next window" "next-window";
            N = binding "Previous window" "previous-window";
            H = repeat "Resize pane left" "resize-pane -L 5";
            J = repeat "Resize pane down" "resize-pane -D 5";
            K = repeat "Resize pane up" "resize-pane -U 5";
            L = repeat "Resize pane right" "resize-pane -R 5";
            "\\" = splitRight;
            "|" = splitRight;
            "-" = splitDown;
            v = splitRight;
            q = binding "Kill pane (or window if last pane)" ''if -F "${multiplePanes}" kill-pane "confirm-before -p 'Kill window? (y/n)' kill-window"'';
            c = newWindow;
            f = findText;
            r = renameWindow;
            s = menu "Session" [
              (item "s" "Switch to session or project" switchSession.command)
              (item "t" "Browse all sessions" "choose-tree -s")
              (item "n" "New session"
                (namePrompt "New session" "-p 'New session name:'" "new-session -s '##{@prompt-name}'").command
              )
              (item "r" "Rename session"
                (namePrompt "Rename session" "-p 'Rename session:' -I '#S'"
                  "rename-session -t '#{session_id}' -- '##{@prompt-name}'"
                ).command
              )
              (item "l" "Last session" lastSession.command)
              (item "d" "Detach" "detach-client")
              (item "x" "Kill session" "confirm-before -p 'Kill session #S? (y/n)' kill-session")
            ];
            w = menu "Window" [
              (item "t" "Browse all windows" "choose-tree -w")
              (item "n" "New window" newWindow.command)
              (item "r" "Rename window" renameWindow.command)
              (item "l" "Last window" lastWindow.command)
              (item "f" "Search panes for text" findText.command)
              (item "m" "Move to new session"
                (namePrompt "Move window to new session" "-p 'New session name:'" (
                  "new-session -s '##{@prompt-name}' ''; "
                  + "move-window -k -s '#{session_id}:#{window_id}' -t ':#{base-index}'"
                )).command
              )
              (item "x" "Kill window" "confirm-before -p 'Kill window #W? (y/n)' kill-window")
            ];
            p = menu "Pane" [
              (item "z" "#{?window_zoomed_flag,Unzoom,Zoom} pane" "resize-pane -Z")
              (item "n" "Show pane numbers" "display-panes")
              (item "m" "#{?pane_marked,Unmark pane,Mark pane}" "select-pane -m")
              (item "J" "#{?${otherMarked},,-}Join marked pane on the right" "join-pane -h -s '{marked}'")
              (item "s" "#{?${otherMarked},,-}Swap with marked pane" "swap-pane -s '{marked}'")
              (item "b" "#{?${multiplePanes},,-}Break pane into new window" "break-pane")
              (item "r" "#{?pane_dead,,-}Restart exited pane" "respawn-pane")
              (item "x" "Kill pane" "confirm-before -p 'Kill pane #P? (y/n)' kill-pane")
            ];
            t = menu "Toggle" [
              (item "e" (checked "pane_synchronized" "Synchronized panes") "setw synchronize-panes")
              (item "m" (checked "mouse" "Mouse") "set mouse")
              (item "b" (checked "@compact_status" "Compact status bar") compactStatus.command)
            ];
            "?" = binding "Search key bindings" "popup -E -w 80% -h 80% -T Keys ${quote keyListCommand}";
            "<" = repeat "Swap window left" "swap-window -d -t -1";
            ">" = repeat "Swap window right" "swap-window -d -t +1";
            "`" = lastWindow;
            Space = switchSession;
            Tab = lastSession;
            Enter = binding "Enter copy mode" "copy-mode";
            y = binding "Quick copy mode in a scratch pane (auto-closes)" ''
              {
                splitw -Ef -l30%
                set-hook -p pane-mode-changed 'if -F "#{!=:#{pane_mode},copy-mode}" "kill-pane"'
                copy-mode -s'{last}'
              }'';
            C-v = binding "Rectangle selection copy mode" ''
              {
                copy-mode
                send -X begin-selection
                send -X rectangle-toggle
              }'';
            b = compactStatus;
            R = binding "Validate and reload config" "popup -EE -w 80% -h 45% -T 'Reload tmux' ${quote reloadCommand}";
            C-l = binding "Clear screen and history (not in full-screen programs)" "if -F '#{alternate_on}' {} { send-keys -R; send-keys C-l; clear-history }";
            C-p = binding "Jump to previous prompt" "if -F '#{alternate_on}' {} { copy-mode; send-keys -X previous-prompt }";
            C-n = binding "Jump to next prompt" "if -F '#{pane_in_mode}' { send-keys -X next-prompt }";
            Home = binding "Scroll to top" "if -F '#{alternate_on}' {} { copy-mode; send-keys -X history-top }";
            End = binding "Return to the live pane" "if -F '#{pane_in_mode}' { send-keys -X cancel }";
            "/" =
              binding "Search this pane's scrollback" ''{ copy-mode; command-prompt -T search -p "(search up)" { send-keys -X search-backward -- "%%" } }'';
            P = binding "Choose buffer to paste" "choose-buffer";
            g = binding "Lazygit" "popup -d '#{pane_current_path}' -w 100% -h 100% -E '${lib.getExe config.programs.lazygit.package}'";
          };
          copy-mode-vi = {
            MouseDown1Pane = binding "Clear selection" ''select-pane \; send -X clear-selection'';
            DoubleClick1Pane = binding "Select word under cursor" ''select-pane \; send -X select-word'';
            TripleClick1Pane = binding "Select line under cursor" ''select-pane \; send -X select-line'';
            S-PageUp = binding "Scroll page up" "send -X page-up";
            S-PageDown = binding "Scroll page down" "send -X page-down";
            C-S-c = binding "Copy selection" "send -X copy-pipe-and-cancel";
            R = binding "Redraw from the live pane" "send -X refresh-from-pane";
            r = binding "Toggle rectangle selection" "send -X rectangle-toggle";
            v = binding "Begin selection" "send -X begin-selection";
            y = binding "Copy selection" "send -X copy-pipe-and-cancel";
            Y = binding "Copy to end of line" "send -X copy-pipe-end-of-line-and-cancel";
            "[" = binding "Jump to previous prompt" "send -X previous-prompt";
            "]" = binding "Jump to next prompt" "send -X next-prompt";
          };
          off.F12 = binding "Restore local prefix for this session" ''set -u prefix \; set -u key-table \; set -u @remote \; refresh-client -S'';
        };

        renderBinding =
          table: key: b:
          "bind-key -T ${quote table} -N ${quote b.note}${
            lib.optionalString (b.repeat or false) " -r"
          } ${quote key} ${b.command}";

        bindingsConfig = lib.concatStringsSep "\n" (
          lib.mapAttrsToList (
            table: keys: lib.concatStringsSep "\n" (lib.mapAttrsToList (renderBinding table) keys)
          ) bindings
        );
      in
      {
        xdg.stateFile."tmux/.keep".text = "";
        programs.tmux = {
          enable = true;
          prefix = "C-Space";
          keyMode = "vi";
          aggressiveResize = true;
          baseIndex = 1;
          clock24 = true;
          escapeTime = 0;
          focusEvents = true;
          historyLimit = 50000;
          terminal = "tmux-256color";
          plugins = [
            pkgs.tmuxPlugins.jump
            {
              plugin = pkgs.tmuxPlugins.tmux-thumbs;
              extraConfig = ''
                set -g @thumbs-key F
                set -g @thumbs-unique enabled
                set -g @thumbs-reverse enabled
                set -g @thumbs-command 'tmux set-buffer -w -- "{}" && tmux display-message -- "Copied ''${THUMB//#/##}"'
                set -g @thumbs-upcase-command '${lib.getExe thumbsOpen} "{}"'
                set -g @thumbs-fg-color '${colors.base04}'
                set -g @thumbs-hint-fg-color '${colors.base00}'
                set -g @thumbs-hint-bg-color '${colors.base0A}'
                set -g @thumbs-select-fg-color '${colors.base0B}'
                set -g @thumbs-multi-fg-color '${colors.base0C}'
              '';
            }
          ];
          extraConfig = lib.mkAfter ''
            source-file ${pkgs.vimPlugins.tokyonight-nvim}/extras/tmux/${user.theme}.tmux

            set -sa terminal-features ",xterm-ghostty:RGB:usstyle:extkeys:hyperlinks:sync"
            set -s editor ${quote (config.home.sessionVariables.EDITOR or "vim")}
            set -s extended-keys on
            set -s extended-keys-format csi-u
            set -g allow-passthrough on
            set -s set-clipboard external
            set -s history-file ${quote "${config.xdg.stateHome}/tmux/history"}

            set -g renumber-windows on
            set -g detach-on-destroy previous
            set -g set-titles on
            set -g set-titles-string "#{pane_title}"
            set -g display-time 5000
            setw -g automatic-rename-format "#{b:pane_current_path}"

            set -g status-style "fg=${colors.base05},bg=default"
            setw -g window-status-style "fg=${colors.base04},bg=default"
            setw -g window-status-current-style "fg=${colors.base0D},bg=default,bold"
            setw -g window-status-activity-style "fg=${colors.base0A},bg=default"
            setw -g copy-mode-match-style "bg=${colors.base0D},fg=${colors.base00}"
            setw -g copy-mode-current-match-style "bg=${colors.base0A},fg=${colors.base00},bold"
            setw -g copy-mode-mark-style "bg=${colors.base0E},fg=${colors.base00}"
            setw -g copy-mode-line-numbers relative
            setw -g pane-border-format "#{?pane_active,#[fg=${colors.base00}#,bg=${colors.base0D}#,bold] ● ACTIVE #[default],#[fg=${colors.base04}]} #{pane_index}:#{b:pane_current_path} · #{pane_current_command} "
            setw -g pane-border-lines simple
            set -g popup-style "bg=default,fg=default"
            set -g popup-border-style "bg=default,fg=${colors.base0D}"
            set -g popup-border-lines rounded
            set -g menu-style "bg=default,fg=${colors.base05}"
            set -g menu-selected-style "bg=${colors.base0D},fg=${colors.base00},bold"
            set -g menu-border-style "bg=default,fg=${colors.base0D}"
            set -g menu-border-lines rounded

            set -g @_safe_client_width "#{?#{client_width},#{client_width},80}"
            set -g @narrow "#{e|<:#{E:@_safe_client_width},80}"
            set -g status-right "#{?@remote,#[fg=${colors.base08}#,bold]REMOTE F12 ,}#[fg=${colors.base0D},bold]#{=/#{?#{E:@narrow},10,24}/…:session_name} #{?#{||:#{E:@narrow},#{@remote}},,#[fg=${colors.base04}]· %H:%M }"
            set -g status-interval 10
            set -g status-position top
            set -g status-justify absolute-centre
            set -g status-left-length 40
            set -g status-right-length 60
            set -g status-left "${statusLeft}"
            set -g @compact_format "#[align=left]#{T:status-left}#[align=right]#{T:status-right}"

            set -g @side-width "#{?#{e|>:#{w;T:status-left},#{w;T:status-right}},#{w;T:status-left},#{w;T:status-right}}"
            set -g @tabs-width "#{e|-:#{E:@_safe_client_width},#{e|+:4,#{e|*:2,#{E:@side-width}}}}"
            set -g @_safe_win_count "#{?#{session_windows},#{session_windows},1}"
            set -g @win-name-min 5
            set -g @win-name-raw "#{e|-:#{e|/:#{E:@tabs-width},#{E:@_safe_win_count}},#{E:@win-name-min}}"
            set -g @win-name-len "#{?#{e|<:#{E:@win-name-raw},#{E:@win-name-min}},#{E:@win-name-min},#{?#{e|>:#{E:@win-name-raw},24},24,#{E:@win-name-raw}}}"
            set -g @win-name-tiny "#{e|<:#{E:@win-name-raw},#{E:@win-name-min}}"
            setw -g window-status-separator "#[fg=${colors.base03}]#{?#{E:@win-name-tiny}, , · }"
            setw -g window-status-format "#I#{?#{E:@win-name-tiny},, #{=/#{E:@win-name-len}/…:#{window_name}}}#[default]#{?window_zoomed_flag, 󰁌,}#{?window_bell_flag, 󰂞,}"
            setw -g window-status-current-format "#I #{=/#{?#{E:@win-name-tiny},16,#{E:@win-name-len}}/…:#{window_name}}#[default]#{?window_zoomed_flag, 󰁌,}#{?window_bell_flag, 󰂞,}"
            setw -g window-status-bell-style "fg=${colors.base08},bold"
            setw -g window-status-last-style "fg=${colors.base05}"

            unbind-key -T copy-mode-vi MouseDragEnd1Pane
            set-hook -g session-closed[0] "run-shell -b '${lib.getExe floatScript} close #{pid} #{s/^.//:hook_session}'"
            set-hook -gw window-layout-changed[0] "setw -F pane-border-status '#{?${multiplePanes},top,off}'"
            ${bindingsConfig}
            if-shell 'test -n "$SSH_TTY"' {
              set-option -g status-position bottom
              set-option -ag status-right "#[fg=${colors.base04}]· #[fg=${colors.base08}#,bold]#{=/#{?#{E:@narrow},8,20}/…:host_short} "
              unbind-key -T root F12
            }
          '';
        };
      };
  };
}
