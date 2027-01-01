#!/usr/bin/env zsh

emulate -L zsh

if [[ ${1-} == preview ]]; then
  if [[ $2 == session ]]; then
    command tmux capture-pane -ep -t "=$3:"
  else
    command eza --tree --level=1 --color=always --icons=always -- "$3"
  fi
  exit
fi

fpath=("${0:A:h:h}/functions" $fpath)
autoload -Uz tmux_attach _tmux_session_name

list_sessions() {
  local id name windows
  local format='#{?session_last_attached,#{session_last_attached},0}'
  format+=' #{session_id} #{session_windows} #{session_name}'
  command tmux list-sessions -F "$format" |
    sort -rn |
    while read -r _ id windows name; do
      [[ $id != "\$${TMUX##*,}" ]] || continue
      print -r -- "session"$'\t'"$name"$'\t'"● $name ($windows)"
    done
}

list_directories() {
  local directory
  command zoxide query -l 2>/dev/null | while IFS= read -r directory; do
    print -r -- "directory"$'\t'"$directory"$'\t'"  ${(D)directory}"
  done
}

switch() {
  if [[ $1 == session ]]; then
    command tmux switch-client -t "=$2:"
  else
    cd -q -- "$2" && tmux_attach "$(_tmux_session_name)"
  fi
}

choice=$(
  {
    list_sessions
    list_directories
  } |
    fzf --delimiter=$'\t' --with-nth=3 --tiebreak=index --keep-right \
      --border=none --prompt='Session> ' \
      --preview="zsh -f ${(q)0:A} preview {1} {2}" \
      --preview-window=nohidden,right:55%,border-left
) || exit 0

fields=("${(@ps:\t:)choice}")
error=$(switch "$fields[1]" "$fields[2]" 2>&1) ||
  command tmux display-message -l -- "${error:-Could not switch session}"
