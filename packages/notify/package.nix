{
  lib,
  stdenv,
  writeShellApplication,
  libnotify,
  terminal-notifier,
  notifierPath ? lib.getExe terminal-notifier,
}:
writeShellApplication {
  name = "notify";
  text = ''
    if [[ $# -eq 0 ]]; then
      printf 'Usage: notify MESSAGE\n' >&2
      exit 2
    fi
  ''
  + (
    if stdenv.hostPlatform.isDarwin then
      ''
        printf '%s' "$*" | "${notifierPath}" -title Terminal
      ''
    else
      ''
        exec ${libnotify}/bin/notify-send -- Terminal "$*"
      ''
  );
}
