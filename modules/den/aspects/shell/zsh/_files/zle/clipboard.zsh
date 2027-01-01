#!/usr/bin/env zsh

autoload -Uz add-zle-hook-widget
typeset -g _zsh_last_cut='' _zsh_seen_clipboard=''

_zsh_read_clipboard() {
  emulate -L zsh
  REPLY=$(
    command pbpaste 2>/dev/null
    print -rn x
  )
  REPLY=${REPLY%x}
}

_zsh_note_cut() {
  emulate -L zsh
  [[ -z ${SSH_CONNECTION-} && $CUTBUFFER != "$_zsh_last_cut" ]] || return 0
  local REPLY
  _zsh_read_clipboard
  _zsh_last_cut=$CUTBUFFER
  _zsh_seen_clipboard=$REPLY
}

_zsh_vi_copy() {
  emulate -L zsh
  zle ".$WIDGET" || return
  _zsh_last_cut=$CUTBUFFER
  _zsh_seen_clipboard=$CUTBUFFER
  print -rn -- "$CUTBUFFER" | command pbcopy 2>/dev/null &|
}

_zsh_vi_put() {
  emulate -L zsh
  local REPLY
  if [[ -z ${SSH_CONNECTION-} ]]; then
    _zsh_note_cut
    _zsh_read_clipboard
    if [[ -n $REPLY && $REPLY != "$_zsh_seen_clipboard" ]]; then
      CUTBUFFER=$REPLY
      _zsh_last_cut=$REPLY
      _zsh_seen_clipboard=$REPLY
    fi
  fi
  zle ".$WIDGET"
}

() {
  local widget
  for widget in vi-yank{,-eol,-whole-line} vi-change{,-eol,-whole-line} \
    vi-delete vi-kill-eol vi-kill-line; do
    zle -N "$widget" _zsh_vi_copy
  done
  for widget in vi-put-after vi-put-before; do
    zle -N "$widget" _zsh_vi_put
  done
}
add-zle-hook-widget line-pre-redraw _zsh_note_cut
