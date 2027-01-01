#!/usr/bin/env zsh

autoload -Uz add-zsh-hook add-zle-hook-widget
zmodload zsh/datetime zsh/parameter zsh/system zsh/zselect
setopt transient_rprompt

typeset -gA _prompt_slow_repos
typeset -g _prompt_git_fd='' _prompt_git_pid='' _prompt_git_pwd=''
typeset -g _prompt_branch='' _prompt_changes='' _prompt_operation=''

typeset -g _prompt_mark=''
if ((! ${+_ksi_state} && ! ${+_ghostty_state})) &&
  [[ -t 1 && $TERM != (dumb|linux) ]]; then
  _prompt_mark=$'%{\e]133;A\a%}'
fi

_prompt_duration() {
  emulate -L zsh
  local -i tenths total hours minutes seconds
  ((tenths = $1 * 10 + 0.5))
  ((total = tenths / 10))
  ((hours = total / 3600, minutes = total % 3600 / 60, seconds = total % 60))
  if ((hours)); then
    REPLY="${hours}h${minutes}m${seconds}s"
  elif ((minutes)); then
    REPLY="${minutes}m${seconds}s"
  else
    REPLY="$seconds.$((tenths % 10))s"
  fi
}

_prompt_git_status() {
  emulate -L zsh
  local line commit counts states
  local -i staged=0 unstaged=0 conflicts=0 untracked=0 ahead=0 behind=0 stashes=0
  _prompt_branch='' _prompt_changes=''

  for line in "${(@f)1}"; do
    case $line in
    '# branch.head '*) _prompt_branch=${line#\# branch.head } ;;
    '# branch.oid '*) commit=${line#\# branch.oid } ;;
    '# branch.ab '*)
      counts=${line#\# branch.ab }
      ahead=${${counts%% *}#+}
      behind=${${counts##* }#-}
      ;;
    '# stash '*) stashes=${line#\# stash } ;;
    '1 '* | '2 '*)
      states=${line[3,4]}
      [[ ${states[1]} == . ]] || ((++staged))
      [[ ${states[2]} == . ]] || ((++unstaged))
      ;;
    '? '*) ((++untracked)) ;;
    'u '*) ((++conflicts)) ;;
    esac
  done

  [[ $_prompt_branch != '(detached)' ]] || _prompt_branch=${commit[1,8]}
  ((! staged)) || _prompt_changes+=" +$staged"
  ((! unstaged)) || _prompt_changes+=" !$unstaged"
  ((! conflicts)) || _prompt_changes+=" =$conflicts"
  ((! untracked)) || _prompt_changes+=" ?$untracked"
  ((! ahead)) || _prompt_changes+=" ⇡$ahead"
  ((! behind)) || _prompt_changes+=" ⇣$behind"
  ((! stashes)) || _prompt_changes+=" *$stashes"
}

_prompt_git_operation() {
  emulate -L zsh
  local git_dir=$1 step_file='' total_file='' step='' total=''
  _prompt_operation=''

  if [[ -d $git_dir/rebase-merge ]]; then
    _prompt_operation=rebase
    step_file=$git_dir/rebase-merge/msgnum
    total_file=$git_dir/rebase-merge/end
  elif [[ -f $git_dir/rebase-apply/applying ]]; then
    _prompt_operation=am
  elif [[ -d $git_dir/rebase-apply ]]; then
    _prompt_operation=rebase
    step_file=$git_dir/rebase-apply/next
    total_file=$git_dir/rebase-apply/last
  elif [[ -f $git_dir/MERGE_HEAD ]]; then
    _prompt_operation=merge
  elif [[ -f $git_dir/CHERRY_PICK_HEAD ]]; then
    _prompt_operation=cherry-pick
  elif [[ -f $git_dir/REVERT_HEAD ]]; then
    _prompt_operation=revert
  elif [[ -f $git_dir/BISECT_LOG ]]; then
    _prompt_operation=bisect
  fi

  if [[ -f $step_file && -f $total_file ]]; then
    step=$(<$step_file)
    total=$(<$total_file)
    if [[ $step == <-> && $total == <1-> ]]; then
      _prompt_operation+=" $step/$total"
    fi
  fi
}

_prompt_git_query() {
  emulate -L zsh
  local git_dir details untracked=normal
  local -F started
  local -i slow=0

  git_dir=$(command git rev-parse --absolute-git-dir 2>/dev/null) || return 0
  ((EPOCHSECONDS - ${_prompt_slow_repos[$git_dir]:-0} >= 300)) || untracked=no

  started=$EPOCHREALTIME
  details=$(
    command git -c core.fsmonitor=false --no-optional-locks status \
      --porcelain=v2 --branch --show-stash --untracked-files=$untracked 2>/dev/null
  ) || return 0
  ((EPOCHREALTIME - started < 0.25)) || slow=1

  print -r -- "$untracked $slow"$'\n'"$git_dir"$'\n'"$details"
}

_prompt_git_read() {
  emulate -L zsh
  local fd=$1 data='' mode git_dir
  local before="$_prompt_branch|$_prompt_changes|$_prompt_operation"
  IFS= read -r -d '' -u $fd data
  exec {fd}<&-
  local -a lines=("${(@f)data}")
  _prompt_branch='' _prompt_changes='' _prompt_operation=''

  if (($#lines >= 2)); then
    mode=${lines[1]% *} git_dir=${lines[2]}
    if [[ $mode == normal ]]; then
      if ((${lines[1]#* })); then
        _prompt_slow_repos[$git_dir]=$EPOCHSECONDS
      elif ((${+_prompt_slow_repos[$git_dir]})); then
        _prompt_slow_repos[$git_dir]=0
      fi
    fi
    _prompt_git_status "${(F)lines[3,-1]}"
    [[ $mode == normal ]] || _prompt_changes+=' ?…'
    _prompt_git_operation "$git_dir"
  fi
  [[ "$_prompt_branch|$_prompt_changes|$_prompt_operation" != "$before" ]]
}

_prompt_git_done() {
  emulate -L zsh
  zle -F $1
  _prompt_git_fd='' _prompt_git_pid=''
  _prompt_git_read $1 || return 0
  _prompt_build
  zle reset-prompt
  zle -R
}

_prompt_git_cancel() {
  emulate -L zsh
  local fd=$_prompt_git_fd pid=$_prompt_git_pid
  [[ -n $fd ]] || return 0
  _prompt_git_fd='' _prompt_git_pid=''
  zle -F $fd
  exec {fd}<&-
  [[ $pid == <-> ]] || return 0
  kill -TERM -$pid 2>/dev/null || kill -TERM $pid 2>/dev/null
}

_prompt_git() {
  emulate -L zsh
  local fd pid
  local -a reply
  _prompt_git_cancel
  if [[ $PWD != "$_prompt_git_pwd" ]]; then
    _prompt_branch='' _prompt_changes='' _prompt_operation=''
    _prompt_git_pwd=$PWD
  fi

  exec {fd}< <(
    print -r -- $sysparams[pid]
    _prompt_git_query 2>/dev/null
  )
  IFS= read -r -u $fd pid
  if [[ ! -o zle ]] || zselect -t 4 -r $fd; then
    _prompt_git_read $fd
  else
    _prompt_git_fd=$fd _prompt_git_pid=$pid
    zle -F -w $fd _prompt_git_done
  fi
}

_prompt_command_status() {
  emulate -L zsh
  local result=$1 code
  shift
  _prompt_failure=$result
  if (($# > 1)); then
    for code; do
      if ((code != 0 && (code != 141 || result != 0))); then
        _prompt_failure="${(j:|:)@}"
        break
      fi
    done
  fi
  [[ $_prompt_failure != 0 ]] || _prompt_failure=''
}

_prompt_job_status() {
  emulate -L zsh
  local state
  local -i jobs=0 stopped=0
  _prompt_jobs=''
  for state; do
    case $state in
    running:*) ((++jobs)) ;;
    suspended*) ((++jobs, ++stopped)) ;;
    esac
  done
  ((jobs)) || return 0
  _prompt_jobs="  $jobs job"
  ((jobs == 1)) || _prompt_jobs+=s
  ((! stopped)) || _prompt_jobs+=" ($stopped stopped)"
}

_prompt_build() {
  emulate -L zsh
  local folder=$_prompt_path branch=$_prompt_branch jobs=$_prompt_jobs
  local environment=$_prompt_environment changes=$_prompt_changes
  local operation=${_prompt_operation:+ $_prompt_operation}
  local connection=${_prompt_connection:+$_prompt_connection }
  local failure=${_prompt_failure:+  ✗ $_prompt_failure}
  local gap=${branch:+  } color=green plain fixed
  local -i available=79 branch_width=${(m)#branch} folder_width excess
  ((! COLUMNS)) || available=$((COLUMNS > 1 ? COLUMNS - 1 : 1))
  typeset -g _prompt_columns=$COLUMNS

  plain="$gap$operation$changes$environment$jobs$failure"
  if ((${(m)#plain} + ${(m)#connection} + ${(m)#folder} + branch_width >
    available)); then
    folder=$_prompt_short_path
  fi

  plain="$connection$folder$plain"
  excess=$((${(m)#plain} + branch_width - available))
  if ((excess > 0 && branch_width > 8)); then
    branch_width=$((branch_width - excess > 8 ? branch_width - excess : 8))
  fi
  ((${(m)#plain} + branch_width <= available)) || environment=''

  plain="$connection$folder$gap$operation$changes$environment$jobs$failure"
  ((${(m)#plain} + branch_width <= available)) || jobs=''

  fixed="$connection$gap$operation$changes$environment$jobs$failure"
  folder_width=${(m)#folder}
  excess=$((${(m)#fixed} + folder_width + branch_width - available))
  if ((excess > 0)); then
    folder_width=$((folder_width > excess ? folder_width - excess : 1))
    if [[ -n $branch ]]; then
      branch_width=$((available - ${(m)#fixed} - folder_width))
      ((branch_width > 0)) || branch_width=1
    fi
  fi

  psvar[1]=$branch
  psvar[3]=$folder
  psvar[4]=$connection
  psvar[5]=$operation$changes
  psvar[6]=$environment
  psvar[7]=$jobs
  psvar[8]=$failure

  PROMPT="%F{yellow}%4v%f%F{cyan}%${folder_width}<…<%3v%<<%f"
  [[ -z $branch ]] ||
    PROMPT+="$gap%F{magenta}%${branch_width}>…>%1v%>>%f"
  PROMPT+='%F{magenta}%5v%f%F{green}%6v%f%F{cyan}%7v%f%F{red}%8v%f'
  if ((${(m)#fixed} + folder_width + branch_width > available)); then
    PROMPT="%${available}>…>%F{red}%8v%f%F{yellow}%4v%f%F{magenta}%5v%f%>>"
  fi
  [[ -z $failure ]] || color=red
  PROMPT="$_prompt_mark$PROMPT"$'\n'"%F{$color}%2v%f "
}

_prompt_notify() {
  emulate -L zsh
  local flags tty latest=''
  command tmux list-clients -F '#{client_activity} #{client_flags} #{client_tty}' \
    2>/dev/null | sort -rn | while read -r _ flags tty; do
      [[ ",$flags," != *,focused,* ]] || return 0
      [[ -n $latest ]] || latest=$tty
    done
  [[ -n $latest && -w $latest ]] || return 0
  print -n -- "\e]9;$1\a" >>|"$latest"
}

_prompt_bell() {
  emulate -L zsh
  local visible
  if [[ -n ${TMUX-} ]]; then
    _prompt_notify "$1"
    visible=$(command tmux display-message -p -t "${TMUX_PANE-}" \
      '#{&&:#{window_active},#{session_attached}}' 2>/dev/null)
    [[ $visible != 1 ]] || return 0
  elif [[ -z ${SSH_CONNECTION-}${SSH_TTY-} ]]; then
    return 0
  fi
  print -n '\a'
}

_prompt_preexec() {
  emulate -L zsh
  [[ -z $_prompt_mark ]] || print -n '\e]133;C\a'
  typeset -gF _prompt_started=$EPOCHREALTIME
  local -a words=("${(@Z:n:)1}")
  words=("${(@)words:#*=*}")
  typeset -g _prompt_command=${${words[1]-}//[^[:alnum:]._\/+-]/}
}

_prompt_precmd() {
  local -a codes=("$?" "${pipestatus[@]}")
  emulate -L zsh
  local -F elapsed
  RPROMPT=''

  if ((${+_prompt_started})); then
    [[ -z $_prompt_mark ]] || print -n "\e]133;D;${codes[1]}\a"
    elapsed=$((EPOCHREALTIME - _prompt_started))
    unset _prompt_started
    local REPLY
    _prompt_duration "$elapsed"
    ((elapsed <= 3)) || RPROMPT="%F{yellow}$REPLY%f"
    if ((elapsed >= 30)); then
      local result=Finished
      ((! codes[1])) || result="Failed (${codes[1]})"
      _prompt_bell "$result: ${_prompt_command:-command}, $REPLY"
    fi
  fi

  _prompt_command_status "${codes[@]}"
  _prompt_job_status "${(@v)jobstates}"
  _prompt_git

  _prompt_connection='' _prompt_environment=''
  [[ -z ${SSH_CONNECTION-}${SSH_TTY-} ]] || _prompt_connection=${(%):-%n@%m}
  [[ -z ${IN_NIX_SHELL-} ]] || _prompt_environment='  (nix)'
  _prompt_path=${(%):-%~}
  _prompt_short_path=${(%):-%1~}
  [[ $_prompt_short_path == "$_prompt_path" ]] ||
    _prompt_short_path="…/$_prompt_short_path"

  psvar[2]='❯'
  _prompt_build
}

_prompt_resize() {
  emulate -L zsh
  if [[ $CONTEXT == start ]] && ((COLUMNS != _prompt_columns)); then
    _prompt_build
    zle reset-prompt
  fi
}

_prompt_cursor() {
  emulate -L zsh
  [[ ! -t 1 || $TERM == dumb ]] || print -n "\e[$1 q"
}

_prompt_keymap() {
  emulate -L zsh
  if [[ $KEYMAP == vicmd ]]; then
    psvar[2]='❮'
    _prompt_cursor 2
  else
    psvar[2]='❯'
    _prompt_cursor 6
  fi
  zle reset-prompt
}

_prompt_line_finish() {
  emulate -L zsh
  if [[ ${PROMPT_TRANSIENT:-1} == 1 && $CONTEXT == start && -n $BUFFER ]] &&
    ((! ZLE_RECURSIVE)); then
    local color=green
    [[ -z $_prompt_failure ]] || color=red
    local PROMPT="$_prompt_mark%F{$color}❯%f " RPROMPT=''
    zle reset-prompt
  fi
  _prompt_cursor 0
}

zle -N _prompt_git_done
add-zsh-hook preexec _prompt_preexec
add-zsh-hook precmd _prompt_precmd
add-zle-hook-widget line-init _prompt_keymap
add-zle-hook-widget keymap-select _prompt_keymap
add-zle-hook-widget line-pre-redraw _prompt_resize
add-zle-hook-widget line-finish _prompt_line_finish

TRAPWINCH() {
  ! zle || zle _prompt_resize
}
