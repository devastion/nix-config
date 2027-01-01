#!/usr/bin/env zsh

bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^F' forward-char
bindkey -M viins '^K' kill-line
bindkey -M viins '^U' backward-kill-line
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^?' backward-delete-char
bindkey -M viins '^[^?' backward-kill-word
bindkey -M viins '^[b' backward-word
bindkey -M viins '^[d' kill-word
bindkey -M viins '^[f' forward-word
bindkey -M viins '^[.' insert-last-word
bindkey -M viins '^[h' run-help
bindkey -M viins '^[[Z' reverse-menu-complete

bindkey -M viins ' ' expand-alias
bindkey -M viins . expand-dots
bindkey -M isearch ' ' self-insert
bindkey -M isearch . self-insert
bindkey -M viins '^M' magic-enter
bindkey -M vicmd '^M' magic-enter
bindkey -M viins '^Z' fg-or-push-input
bindkey -M viins '^X?' find-key
bindkey -M viins '^X^I' fzf-completion
bindkey -M viins '^X^E' edit-command-line
bindkey -M viins '^X^S' sudo-toggle
bindkey -M visual v edit-command-line
bindkey -M vicmd K tmux-man
bindkey -M viins "^X'" toggle-quotes
bindkey -M vicmd '#' toggle-comment

() {
  local keymap key kind
  for keymap in viins vicmd; do
    bindkey -M "$keymap" -r '^G'
    for kind in branch commit tag stash; do
      bindkey -M "$keymap" "^G${kind[1]}" "git-pick-$kind"
    done
    for key in '^[[H' '^[OH' '^[[1~'; do
      bindkey -M "$keymap" "$key" beginning-of-line
    done
    for key in '^[[F' '^[OF' '^[[4~'; do
      bindkey -M "$keymap" "$key" end-of-line
    done
    for key in '^[[1;5D' '^[[5D' '^[Od'; do
      bindkey -M "$keymap" "$key" backward-word
    done
    for key in '^[[1;5C' '^[[5C' '^[Oc'; do
      bindkey -M "$keymap" "$key" forward-word
    done
    bindkey -M "$keymap" '^[[3~' delete-char
  done

  for keymap in viopp visual; do
    for key in {a,i}{'(',')','[',']','{','}','<','>',b,B}; do
      bindkey -M "$keymap" "$key" select-bracketed
    done
    for key in {a,i}{\',\",\`}; do
      bindkey -M "$keymap" "$key" select-quoted
    done
  done
}

bindkey -M vicmd -r s
bindkey -M visual -r s
bindkey -M vicmd sa add-surround
bindkey -M vicmd sd delete-surround
bindkey -M vicmd sr change-surround
bindkey -M visual sa add-surround

bindkey -M visual y vi-yank
bindkey -M viopp y vi-yank-whole-line
