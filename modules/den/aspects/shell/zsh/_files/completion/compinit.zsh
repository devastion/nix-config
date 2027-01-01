#!/usr/bin/env zsh

typeset +x FPATH

_zsh_run_compinit() {
  emulate -L zsh
  local dump=$_zsh_compdump
  local folders="${(j: :)${(@)fpath:A}}"

  autoload -Uz compinit
  if [[ -r $dump && -r $dump.folders && $(<$dump.folders) == "$folders" ]]; then
    compinit -C -d "$dump"
  else
    command mkdir -p -- "${dump:h}"
    command rm -f -- "$dump" "$dump.folders"
    compinit -i -d "$dump" && print -r -- "$folders" >"$dump.folders"
  fi
  _comp_options+=(globdots)
}
_zsh_run_compinit
unfunction _zsh_run_compinit

compdef _gnu_generic fzf jless nix-index
compdef _directories zi
((! ${+_comps[eza]})) || compdef eza-ls=eza
((! ${+_comps[lazygit]})) || compdef lg=lazygit
((! ${+_comps[yazi]})) || compdef y=yazi

zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' '+r:|[._-]=* r:|=*' '+l:|=*'
zstyle ':completion:*' accept-exact-dirs true
zstyle ':completion:*' squeeze-slashes true

zstyle ':completion:*' menu no
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '[%d]'
zstyle -e ':completion:*' list-colors 'reply=( ${(s.:.)LS_COLORS-} )'

zstyle ':completion:*:(cd|mv|cp):*' ignore-parents parent pwd
zstyle ':completion:*:(rm|rmdir|kill|diff|cp|mv|trash):*' ignore-line other
zstyle ':completion:*:git-(add|rm|restore|stash):*' ignore-line other
zstyle ':completion:*:git-(checkout|switch):*' sort false

zstyle ':completion:*:functions' ignored-patterns '(_*|pre(cmd|exec))'
zstyle ':completion:*:*:-subscript-:*' tag-order indexes parameters
zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*:manuals.*' insert-sections true
zstyle ':completion:*:*:kill:*:processes' insert-ids single
zstyle ':completion:*:*:kill:*:processes' command \
  'ps -U "$UID" -o pid,user,%cpu,%mem,comm'
