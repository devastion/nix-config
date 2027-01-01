#!/usr/bin/env zsh

_history_boundary="(^|[[:space:];&|(=?\"'])"

_history_secret_name='(token|secret([_-](access[_-])?key)?|passw(or)?d|passphrase|credentials?'
_history_secret_name+='|api[_-]?key|access[_-]?key|private[_-]?key|age[_-]?key)'

_history_assignment="${_history_boundary}(pgpassword|mysql_pwd|rediscli_auth"
_history_assignment+="|([a-z0-9_]*_)?${_history_secret_name}(_[a-z0-9_]*)?)[+]?="

_history_auth_header='(proxy-)?authorization:[[:blank:]]*(basic|bearer)[[:blank:]]+'

_history_key_header='[a-z0-9-]*(api-?key|token|secret|authorization)[a-z0-9-]*:'
_history_key_header+='[[:blank:]]*'

_history_known_token='(^|[^[:alnum:]])(sk-[a-z0-9_-]{16,}|gh[pousr]_[a-z0-9]{20,}'
_history_known_token+='|github_pat_[a-z0-9_]{20,}|npm_[a-z0-9]{20,}'
_history_known_token+='|glpat-[a-z0-9_-]{16,}|xox[abprs]-[a-z0-9-]{10,}'
_history_known_token+='|akia[a-z0-9]{16}|age-secret-key-1[a-z0-9]{40,}'
_history_known_token+='|aiza[a-z0-9_-]{35}|hc-ping\.com/[0-9a-f-]{36})'

_history_password_flag_tools='(mysql|mysqldump|mysqladmin|mariadb|mariadb-dump|mariadb-admin)'
_history_login_tools='(docker|podman|nerdctl)'
_history_spaced_password_tools='(mongosh|mongo|mongodump|mongorestore|mongoexport|mongoimport)'
_history_archive_tools='(zip|unzip)'

_history_secret_setting="([a-z0-9_.]*[_.])?${_history_secret_name}(_[a-z0-9_]*)?"
_history_openssl_pass='-pass(in|out)?'

setopt hist_no_functions hist_no_store hist_reduce_blanks
setopt hist_allow_clobber no_bang_hist no_hist_beep

zshaddhistory() {
  emulate -L zsh -o extended_glob
  local MATCH MBEGIN MEND
  local -a match mbegin mend

  local secret_option="^--([[:alnum:]_-]*[-_])?${_history_secret_name}$"

  local credential_url='(^|=)[[:alpha:]][[:alnum:]+.-]*://'
  credential_url+='[^/@[:space:]]*:[^/@[:space:]]+@'

  local auth_header="^((--header=)|-h)?${_history_auth_header}[^[:space:]]"
  local key_header="^${_history_key_header}[^[:space:]]"

  local password_flag_tool="^(.*/)?${_history_password_flag_tools}$"
  local login_tool="^(.*/)?${_history_login_tools}$"
  local spaced_password_tool="^(.*/)?${_history_spaced_password_tools}$"
  local archive_tool="^(.*/)?${_history_archive_tools}$"
  local secret_setting="^${_history_secret_setting}$"
  local openssl_pass="^${_history_openssl_pass}$"

  local curl_user='-[aBfGgIiJjkLlNnOpqRSsvZ0-9]#[uU]'

  local word token raw header tool='' previous='' raw_previous='' before_previous=''
  local -a words=("${(Z:C:)1}")
  for word in "${(Z:c:)1}"; do
    [[ $word == \#* ]] || continue
    word=${word##\##}
    words+=(${(z)word} ${=word})
  done

  local -i is_curl=0 is_aws=0
  for token in "${words[@]}"; do
    raw=${(Q)token}
    word=${(L)raw}

    [[ $word =~ $_history_assignment ]] && return 2
    [[ ${word%%=*} =~ $secret_option ]] && return 2
    [[ $word =~ $credential_url ]] && return 2
    [[ $word =~ $auth_header ]] && return 2
    [[ $word =~ $_history_known_token || $word == *:_authtoken=?* ]] && return 2

    header=${word#(-h|--header=)}
    if [[ $header != "$word" || $previous == (-h|--header) ]]; then
      [[ $header =~ $key_header ]] && return 2
    fi

    [[ $word == (|*/)curl ]] && is_curl=1
    if ((is_curl)); then
      if [[ $raw_previous == (${~curl_user}|--user|--proxy-user) ]]; then
        [[ $word == ?*:?* ]] && return 2
      fi
      [[ $raw == (${~curl_user}|--user=|--proxy-user=)?*:?* ]] && return 2
    fi

    if [[ $token == (';'|'&'|'&&'|'|'|'||'|'|&'|'('|')'|'{'|'}') ]]; then
      tool='' before_previous=$previous previous=$word raw_previous=$raw
      continue
    fi

    [[ $previous =~ $openssl_pass && $word == pass:?* ]] && return 2

    [[ $word == (|*/)aws ]] && is_aws=1
    if ((is_aws)) && [[ $before_previous == set && -n $raw ]]; then
      [[ $previous =~ $secret_setting ]] && return 2
    fi

    case $tool in
    password-flag)
      [[ $raw == -p?* ]] && return 2
      ;;
    sshpass)
      [[ $raw == -p?* || ($raw_previous == -p && -n $raw) ]] && return 2
      [[ $raw == -* || $raw_previous == -[dfP] ]] || tool=''
      ;;
    registry)
      [[ $raw != login ]] || tool=login
      ;;
    login)
      [[ $raw == -p?* || ($raw_previous == -p && -n $raw) ]] && return 2
      ;;
    redis)
      [[ $raw == (-a|--pass=)?* || ($raw_previous == (-a|--pass) && -n $raw) ]] && return 2
      ;;
    archive)
      [[ $raw == -P?* || ($raw_previous == -[[:alnum:]]#P && -n $raw) ]] && return 2
      ;;
    esac
    if [[ $raw =~ $password_flag_tool ]]; then
      tool=password-flag
    elif [[ $raw == (|*/)sshpass ]]; then
      tool=sshpass
    elif [[ $tool != login && $raw =~ $login_tool ]]; then
      tool=registry
    elif [[ $raw =~ $spaced_password_tool ]]; then
      tool=login
    elif [[ $raw == (|*/)redis-cli ]]; then
      tool=redis
    elif [[ $raw =~ $archive_tool ]]; then
      tool=archive
    fi

    before_previous=$previous previous=$word raw_previous=$raw
  done
  return 0
}
