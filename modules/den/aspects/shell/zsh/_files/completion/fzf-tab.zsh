#!/usr/bin/env zsh

zstyle ':fzf-tab:*' use-fzf-default-opts no
zstyle ':fzf-tab:*' fzf-min-height 12
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:*' fzf-flags --preview-window=hidden,right:55%,border-left
zstyle ':fzf-tab:*' fzf-bindings \
  ctrl-j:down ctrl-k:up ctrl-l:clear-query ctrl-t:toggle \
  '?:toggle-preview' alt-j:preview-down alt-k:preview-up

zstyle ':fzf-tab:*' fzf-preview \
  "zsh -f ${(q)_zsh_files}/scripts/fzf-preview.zsh file"' "$realpath"'
zstyle ':fzf-tab:complete:*:options' fzf-preview ''
zstyle ':fzf-tab:complete:trash:argument-rest:*' fzf-preview ''
zstyle ':fzf-tab:complete:git-(checkout|switch|log):argument-*' fzf-preview '
  git --no-pager log -20 --color=always --oneline --decorate \
    --end-of-options "$word" -- 2>/dev/null
'
zstyle ':fzf-tab:complete:git-show:argument-*' fzf-preview '
  git --no-pager show --color=always --stat \
    --end-of-options "$word" -- 2>/dev/null
'
zstyle ':fzf-tab:complete:git-(add|diff|restore):argument-*' fzf-preview \
  "zsh -f ${(q)_zsh_files}/scripts/fzf-preview.zsh diff"' "${realpath:-$word}"'
zstyle ':fzf-tab:complete:tmux_attach:*' fzf-flags --preview-window=nohidden
zstyle ':fzf-tab:complete:tmux_attach:*' fzf-preview '
  tmux list-windows -t "=$word:" \
    -F "window #{window_index}: #{window_name} (#{window_panes} panes)"
  tmux list-panes -t "=$word:" \
    -F "  pane #{pane_index}: #{pane_current_command} — #{pane_current_path}"
'
