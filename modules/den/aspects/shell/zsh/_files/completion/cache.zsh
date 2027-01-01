#!/usr/bin/env zsh

typeset -g _zsh_compdump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump-$ZSH_VERSION"

zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "${_zsh_compdump:h}/cache"

_zsh_compile_compdump() {
  emulate -L zsh
  local dump=$_zsh_compdump
  [[ -s $dump ]] || return 0
  [[ ! $dump.zwc -nt $dump ]] || return 0
  {
    local work="$dump.$$.zwc"
    zcompile -U "$work" "$dump" && command mv -f -- "$work" "$dump.zwc" ||
      command rm -f -- "$work"
  } &>/dev/null &|
}
