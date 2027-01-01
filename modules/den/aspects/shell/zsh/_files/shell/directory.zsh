#!/usr/bin/env zsh

typeset -ga _zsh_directory_past _zsh_directory_future

_zsh_record_directory() {
  if ((${+_zsh_directory_stepping})) ||
    [[ -z $OLDPWD || $OLDPWD == "$PWD" ]]; then
    return 0
  fi
  _zsh_directory_past+=("$OLDPWD")
  (($#_zsh_directory_past <= 50)) || shift _zsh_directory_past
  _zsh_directory_future=()
}

_zsh_directory_step() {
  local _zsh_directory_stepping=1 previous=$PWD direction=$1 target
  local -a visited
  if [[ $direction == back ]]; then
    visited=("${_zsh_directory_past[@]}")
  else
    visited=("${_zsh_directory_future[@]}")
  fi

  while (($#visited)); do
    target=${visited[-1]}
    shift -p visited
    if [[ $direction == back ]]; then
      _zsh_directory_past=("${visited[@]}")
    else
      _zsh_directory_future=("${visited[@]}")
    fi
    builtin cd -- "$target" 2>/dev/null || continue
    if [[ $direction == back ]]; then
      _zsh_directory_future+=("$previous")
    else
      _zsh_directory_past+=("$previous")
    fi
    return 0
  done

  print -ru2 -- 'No accessible folder in that direction'
  return 1
}

_zsh_directory_widget() {
  emulate -L zsh
  local direction=${WIDGET#directory-}
  [[ $CONTEXT == start ]] || return 0
  if [[ $direction == back ]]; then
    (($#_zsh_directory_past)) || return 0
  else
    (($#_zsh_directory_future)) || return 0
  fi
  [[ -z $BUFFER ]] || zle .push-line
  BUFFER=" _zsh_directory_step $direction"
  zle accept-line
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _zsh_record_directory

zle -N directory-back _zsh_directory_widget
zle -N directory-forward _zsh_directory_widget
ZSH_AUTOSUGGEST_CLEAR_WIDGETS+=(directory-back directory-forward)

() {
  local keymap key
  for keymap in viins vicmd; do
    for key in '^[[1;3D' '^[^[[D' '^[^[OD'; do
      bindkey -M "$keymap" "$key" directory-back
    done
    for key in '^[[1;3C' '^[^[[C' '^[^[OC'; do
      bindkey -M "$keymap" "$key" directory-forward
    done
  done
}

if [[ -n $NVIM ]]; then
  _zsh_report_folder() {
    print -rn -- $'\e]7;kitty-shell-cwd://'"${PWD//[[:cntrl:]]/}"$'\a'
  }
  precmd_functions+=(_zsh_report_folder)
fi
