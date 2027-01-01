#!/usr/bin/env zsh

typeset -gA _zsh_pipes=(
  L '|& less' G '|& grep' C '|& pbcopy' CC "| tr -d '\\n' | pbcopy"
  H '|& head' T '|& tail' W '|& wc -l' S '|& sort' R '|& sort -rn'
  COL '|& column -t' NE '2>/dev/null' NUL '&>/dev/null'
)
typeset -gA _zsh_globs=(
  ZF '*(.L0)'
  ZD '*(/^F)'
  FD '*(F)'
  AF '**/*(.)'
  AD '**/*(/)'
  AS '**/*(@)'
  AX '**/*(*)'
  AP '**/*(p)'
  AH '**/.*(.)'
  AE '*'
  NF '*(.om[1])'
  ND '*(/om[1])'
  NS '*(@om[1])'
  OF '*(.om[-1])'
  OD '*(/om[-1])'
  OS '*(@om[-1])'
  N3 '*(.om[1,3])'
  N10 '*(.om[1,10])'
  MH '*(.mh-1)'
  MD '*(.m-1)'
  MW '*(.mw-1)'
  MO '*(.m+30)'
  LF '*(.OL[1])'
  SF '*(.OL[-1])'
  L10 '*(.OL[1,10])'
  G1 '*(.Lk+1024)'
  S1 '*(.Lk-100)'
  ME '*(U)'
  NM '*(^U)'
  WX '*(.W)'
  BL '**/*(-@)'
  EX '*(*)'
  HF '*(.^D)'
  IMG '*.(jpg|jpeg|png|gif|webp|avif|heic)'
  VID '*.(mp4|mkv|mov|avi|webm)'
  AUD '*.(mp3|flac|ogg|m4a|wav)'
  PDF '*.pdf'
  LOG '*.log'
  TAR '*.(tar|tar.gz|tgz|tar.xz|zip|7z)'
)

_zsh_can_expand() {
  emulate -L zsh
  local word=$1 heredoc='<<'
  [[ -n $word && $LBUFFER == *"$word" && $CONTEXT != vared ]] || return 1
  [[ -z $RBUFFER || $RBUFFER == [[:space:]]* ]] || return 1
  shift
  [[ $CONTEXT != cont ]] || ((! ${@[(Ie)$heredoc]} && ! ${@[(Ie)$heredoc-]}))
}

_zsh_expand_alias() {
  emulate -L zsh -o extended_glob
  local -a tokens=("${(@Z:c:)${:-$PREBUFFER$LBUFFER}}")
  local word=${tokens[-1]-} previous=${tokens[-2]-} value=''
  local -a pipes=('|' '|&') openers=('' ';' '&' '&&' '|' '||' '|&' '(')

  if _zsh_can_expand "$word" "${tokens[@]}"; then
    if [[ -n ${_zsh_pipes[$word]-} && $CONTEXT == start && -n $previous ]] &&
      ((! ${pipes[(Ie)$previous]})); then
      value=${_zsh_pipes[$word]}
    elif [[ -n ${_zsh_globs[$word]-} && -z ${reswords[(re)$previous]-} ]] &&
      ((! ${openers[(Ie)$previous]})); then
      value=${_zsh_globs[$word]}
    elif [[ -n ${_zsh_abbreviations[$word]-} ]] &&
      ((${openers[(Ie)$previous]})); then
      value=${aliases[$word]-}
    fi
  fi

  if [[ -n $value ]]; then
    LBUFFER="${LBUFFER%"$word"}${value%%[[:blank:]]#} "
  else
    zle self-insert
  fi
}

_zsh_magic_enter() {
  emulate -L zsh
  if [[ $CONTEXT == start && -z $BUFFER && ${MAGIC_ENTER:-1} != 0 ]]; then
    if command git rev-parse --show-toplevel &>/dev/null; then
      BUFFER=' git status -sb'
    else
      BUFFER=' ls'
    fi
  elif [[ $CONTEXT == start && $BUFFER == *[[:space:]]--help ]]; then
    local -a tokens=("${(@Z:c:)BUFFER}")
    if [[ ${tokens[-1]} == --help ]] && ((! ${tokens[(Ie)--]})); then
      BUFFER+=' 2>&1 | bat --language=help --style=plain'
    fi
  fi
  zle accept-line
}

_zsh_expand_dots() {
  emulate -L zsh -o extended_glob
  local -a tokens=("${(@Z:c:)LBUFFER}")
  if [[ ${tokens[-1]-} == (../)#.. && $LBUFFER == *"${tokens[-1]}" ]]; then
    LBUFFER+=/..
  else
    zle self-insert
  fi
}

_zsh_toggle_quotes() {
  emulate -L zsh
  local left=${LBUFFER##*[[:space:]]} right=${RBUFFER%%[[:space:]]*}
  local word=$left$right
  [[ -n $word ]] || return 0
  LBUFFER=${LBUFFER%"$left"}
  RBUFFER=${RBUFFER#"$right"}
  if [[ $word == \"*\" ]]; then
    LBUFFER+=${${word#\"}%\"}
  else
    LBUFFER+="\"$word\""
  fi
}

_zsh_toggle_comment() {
  emulate -L zsh
  local left=$LBUFFER right=$RBUFFER newline=$'\n'
  if [[ $BUFFER == '#'* ]]; then
    left=${left//$newline\#/$newline}
    right=${right//$newline\#/$newline}
    if [[ -n $left ]]; then
      left=${left#\#}
    else
      right=${right#\#}
    fi
  else
    left="#${left//$newline/$newline#}"
    right=${right//$newline/$newline#}
  fi
  BUFFER=$left$right
  CURSOR=$#left
}

_zsh_fg_or_push_input() {
  emulate -L zsh
  local job
  if [[ -n $BUFFER || $CONTEXT != start ]]; then
    zle .push-input
    return
  fi
  for job in ${(Onk)jobstates}; do
    if [[ ${jobstates[$job]} == suspended* ]]; then
      BUFFER=" fg %$job"
      zle accept-line
      return
    fi
  done
  zle -M 'No suspended jobs'
}

_zsh_find_key() {
  emulate -L zsh
  local choice
  choice=$(fkeys)
  zle reset-prompt
  [[ -z $choice ]] || zle -M "$choice"
}

_zsh_toggle_sudo() {
  emulate -L zsh
  local -i position=$CURSOR
  if [[ $BUFFER == 'sudo '* ]]; then
    BUFFER=${BUFFER#sudo }
    CURSOR=$((position > 5 ? position - 5 : 0))
  else
    BUFFER="sudo $BUFFER"
    CURSOR=$((position + 5))
  fi
}

_git_pick() {
  emulate -L zsh
  local kind=${WIDGET#git-pick-} preview choice
  local -a list
  if ! command git rev-parse --show-toplevel &>/dev/null; then
    zle -M 'Not in a Git repository'
    return
  fi

  case $kind in
  branch)
    list=(
      for-each-ref --sort=-committerdate '--format=%(refname:short)'
      refs/heads/ refs/remotes/
    )
    preview='git log --oneline --graph --color=always -n 25'
    preview+=' --end-of-options {1} --'
    ;;
  commit)
    list=(log --color=always '--format=%h %C(auto)%d %s')
    preview='git show --color=always --stat --end-of-options {1} --'
    ;;
  tag)
    list=(tag --sort=-creatordate)
    preview='git show --color=always --stat --end-of-options {1} --'
    ;;
  stash)
    list=(stash list '--format=%gd %gs')
    preview='git stash show --color=always -p {1}'
    ;;
  esac

  choice=$(
    command git "${list[@]}" 2>/dev/null |
      SHELL=/bin/sh command fzf --ansi --no-multi --no-sort --height=60% \
        --prompt="$kind> " --preview="$preview"
  )
  zle reset-prompt
  [[ -z $choice ]] || LBUFFER+="${(q-)choice%% *} "
}

_tmux_man() {
  emulate -L zsh
  local word="${LBUFFER##*[[:space:]]}${RBUFFER%%[[:space:]]*}"
  word=${(Q)word}
  if [[ -n ${TMUX-} && -n $word && $word != -* ]] &&
    command man -w -- "$word" &>/dev/null &&
    command tmux split-window -h -c "$PWD" man -- "$word"; then
    return
  fi
  zle run-help
}

unalias run-help 2>/dev/null
autoload -Uz run-help run-help-git run-help-sudo
autoload -Uz bracketed-paste-url-magic edit-command-line surround select-bracketed select-quoted

zle -N expand-alias _zsh_expand_alias
zle -N magic-enter _zsh_magic_enter
zle -N expand-dots _zsh_expand_dots
zle -N toggle-quotes _zsh_toggle_quotes
zle -N toggle-comment _zsh_toggle_comment
zle -N bracketed-paste bracketed-paste-url-magic
zle -N fg-or-push-input _zsh_fg_or_push_input
zle -N find-key _zsh_find_key
zle -N sudo-toggle _zsh_toggle_sudo
zle -N edit-command-line
zle -N add-surround surround
zle -N delete-surround surround
zle -N change-surround surround
zle -N select-bracketed
zle -N select-quoted
zle -N tmux-man _tmux_man
() {
  local kind
  for kind in branch commit tag stash; do
    zle -N "git-pick-$kind" _git_pick
  done
}

typeset -gaU ZSH_AUTOSUGGEST_CLEAR_WIDGETS
ZSH_AUTOSUGGEST_CLEAR_WIDGETS+=(magic-enter fg-or-push-input)
