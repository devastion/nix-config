{
  lib,
  stdenv,
  symlinkJoin,
  uutils-coreutils-noprefix,
  wl-clipboard,
  writeShellApplication,
}:
let
  inherit (stdenv.hostPlatform) isDarwin isLinux;
  inSsh = ''[[ -n "''${SSH_CONNECTION-''${SSH_TTY-''${SSH_CLIENT-}}}" ]]'';
  linuxInputs = lib.optionals isLinux [ wl-clipboard ];

  pbcopy = writeShellApplication {
    name = "pbcopy";
    runtimeInputs = [ uutils-coreutils-noprefix ] ++ linuxInputs;
    text = ''
      if ! ${inSsh}; then
        ${
          if isDarwin then
            ''exec /usr/bin/pbcopy "$@"''
          else
            ''
              if [[ -n "''${WAYLAND_DISPLAY-}" ]]; then
                exec wl-copy "$@"
              fi
            ''
        }
      fi
      if ! : 2>/dev/null >/dev/tty; then
        printf 'pbcopy: no local clipboard or terminal for OSC 52\n' >&2
        exit 1
      fi
      payload=$(head -c 75001 | base64 | tr -d '\n') || exit 1
      if (( ''${#payload} > 100000 )); then
        echo "pbcopy: OSC 52 input exceeds 75000 bytes" >&2
        exit 1
      fi
      osc52=$'\e]52;c;'"$payload"$'\a'
      if [[ -n "''${TMUX-}" ]]; then
        osc52=$'\ePtmux;\e'"$osc52"$'\e\\'
      fi
      printf '%s' "$osc52" >/dev/tty
    '';
  };

  pbpaste = writeShellApplication {
    name = "pbpaste";
    runtimeInputs = linuxInputs;
    text = ''
      if ${inSsh}; then
        printf 'pbpaste: clipboard reads are disabled over SSH\n' >&2
        exit 1
      fi
      ${
        if isDarwin then
          ''exec /usr/bin/pbpaste "$@"''
        else
          ''
            if [[ -n "''${WAYLAND_DISPLAY-}" ]]; then
              exec wl-paste --no-newline "$@"
            fi
            printf 'pbpaste: no clipboard backend found\n' >&2
            exit 1
          ''
      }
    '';
  };

  pbclear = writeShellApplication {
    name = "pbclear";
    runtimeInputs = [
      pbcopy
      pbpaste
      uutils-coreutils-noprefix
    ];
    text = ''
      if [[ $# -gt 1 ]]; then
        printf 'Usage: pbclear [SECONDS]\n' >&2
        exit 2
      fi
      delay=''${1:-45}
      if [[ ! $delay =~ ^[0-9]+$ ]]; then
        printf 'pbclear: delay must be a whole number of seconds\n' >&2
        exit 2
      fi
      before=$(pbpaste | sha256sum) || exit 1
      (
        sleep "$delay"
        current=$(pbpaste | sha256sum) || exit 0
        [[ "$current" == "$before" ]] && pbcopy </dev/null
      ) </dev/null >/dev/null 2>&1 &
    '';
  };

  ccat = writeShellApplication {
    name = "ccat";
    runtimeInputs = [
      pbcopy
      uutils-coreutils-noprefix
    ];
    text = ''
      if [[ $# -eq 0 ]]; then
        printf 'Usage: ccat FILE...\n' >&2
        exit 2
      fi
      for file in "$@"; do
        if [[ "$file" != "-" && (! -e $file || -d $file) ]]; then
          printf 'ccat: not a file: %s\n' "$file" >&2
          exit 1
        fi
      done
      cat -- "$@" | pbcopy
    '';
  };
in
symlinkJoin {
  name = "clipboard";
  paths = [
    pbcopy
    pbpaste
    pbclear
    ccat
  ];
}
