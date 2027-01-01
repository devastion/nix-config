#!/usr/bin/env zsh

typeset -gA _zsh_abbreviations

zalias() {
  emulate -L zsh
  if (($# != 1)) || [[ $1 != ?*=?* ]]; then
    print -ru2 -- 'Usage: zalias NAME=VALUE'
    return 2
  fi
  builtin alias -- "$1" || return
  _zsh_abbreviations[${1%%=*}]=1
}

alias '$'=' ' '%'=' '

alias :q='exit' /q='exit'
alias v='${=EDITOR}'
alias help='run-help'
alias type='type -a'
alias dirs='dirs -v'

alias ..='up' ...='up 2' ....='up 3'
alias df='df -h' du='du -h' duh='du -sh ./[^.]*'

autoload -Uz zmv
alias zcp='zmv -C' zln='zmv -L'

alias pbc='pbcopy' pbp='pbpaste'
alias cpwd='print -rn -- "$PWD" | command pbcopy'

alias sha='sha256sum'
alias timestamp="date '+%Y-%m-%d %H:%M:%S'"
alias utc='date -u +%Y-%m-%dT%H:%M:%SZ'
alias unixepoch='date +%s'
alias publicip='curl -fsSL --max-time 5 https://ifconfig.me'

alias print256='print_color' timezsh='time_zsh' imgtojpg='img_to_jpg'

zalias dco='docker compose'
zalias dcb='docker compose build'
zalias dcd='docker compose down'
zalias dcl='docker compose logs -f'
zalias dcp='docker compose ps'
zalias dcr='docker compose restart'
zalias dcs='docker compose stop'
zalias dcu='docker compose up -d'
zalias dcx='docker compose exec'
zalias dps='docker ps'

zalias nb='nix build'
zalias nd='nix develop'
zalias ne='nix eval'
zalias nfc='nix flake check'
zalias nfu='nix flake update'
zalias nrn='nix run'
zalias nsh='nix shell'

zalias nr='npm run'
zalias pnr='pnpm run'

zalias vpc='vp check'
zalias vpf='vp fmt'
zalias vpt='vp test'

zalias wtl='wt list'
zalias wtm='wt merge'
zalias wtr='wt remove'

if ((${+commands[wt]})); then
  ((! ${+commands[claude]})) || alias wsc='wt switch --create --execute=claude'
  ((! ${+commands[codex]})) || alias wsx='wt switch --create --execute=codex'
  ((! ${+commands[pi]})) || alias wsp='wt switch --create --execute=pi'
fi

if ((${+commands[eza]})); then
  alias l="eza-ls --git --icons=auto --group --group-directories-first \
--color-scale=age --time-style=long-iso"
  alias ll='l --long --header --octal-permissions --binary'
  alias la='ll -a --git-ignore'
  alias l1='l --oneline --all'
  alias ls='ll -a --time-style=relative'
  alias ls.dirs='ls --only-dirs' ls.files='ls --only-files'
  alias ls.hidden='ls -d .*'
  alias ls.sort.modified='ls --sort=modified -r'
  alias ls.sort.size='ls --sort=size -r' ls.sort.name='ls --sort=name'
  alias ls.grid='l --grid' lgrid='ls.grid'
  alias lst='eza --tree --icons=auto --git --group-directories-first --all'
  alias lst1='lst --level=1' lst2='lst --level=2' lst3='lst --level=3'
fi

if ((${+commands[tmux]})); then
  alias ta='tmux_attach' tls='tmux_list'
  alias tks='tmux_kill' tksa='tmux_kill_others' tksv='tmux_kill_server'
  alias tsend='tmux_send' tt='tmux_send'
fi

() {
  local tool
  for tool in nix nix-shell nh darwin-rebuild nixos-rebuild; do
    alias "$tool=noglob $tool"
  done
}

_zsh_list_gzip() {
  if [[ $1 == *.tar.gz ]]; then
    command tar -tf "$@"
  else
    command gzip -l -- "$@"
  fi
}
alias -s gz='_zsh_list_gzip' tgz='tar -tf' {zip,war}='unzip -l' pdf='pdfinfo'
alias -s {avif,gif,heic,jpeg,jpg,png,webp,html,mkv,mov,mp4}="$_zsh_nix[opener]"
alias -s {csv,doc,docx,odp,ods,odt,ppt,pptx,xls,xlsm,xlsx}="$_zsh_nix[opener]"

_zsh_sudo() {
  emulate -L zsh
  if [[ ${1-} != exec ]]; then
    _zsh_terminal_sudo "$@"
    return
  fi
  shift
  if ((! $#)); then
    print -ru2 -- 'sudo exec: missing command'
    return 2
  fi
  ((EUID)) || exec "$@"
  exec command sudo "$@"
}

_zsh_wrap_sudo() {
  emulate -L zsh
  [[ ${functions[sudo]-} != *_zsh_sudo* ]] || return 0
  if ((${+functions[sudo]})); then
    functions -c sudo _zsh_terminal_sudo
  else
    _zsh_terminal_sudo() {
      command sudo "$@"
    }
  fi
  sudo() {
    _zsh_sudo "$@"
  }
}
zsh-defer -a _zsh_wrap_sudo

_zsh_forget_sudo() {
  emulate -L zsh
  ((! ZSH_SUBSHELL)) && [[ -t 0 ]] && ((${+commands[sudo]})) || return 0
  command sudo -k 2>/dev/null
}
autoload -Uz add-zsh-hook
add-zsh-hook zshexit _zsh_forget_sudo

if ((${+_git_aliases})); then
  alias g='git'
  () {
    local name
    for name in "g${^_git_aliases[@]}"; do
      ((${+commands[$name]} || ${+builtins[$name]} || ${+functions[$name]} ||
      ${+aliases[$name]} || ${+reswords[(r)$name]})) ||
        zalias "$name=git ${name#g}"
    done
  }
  unset _git_aliases
fi
