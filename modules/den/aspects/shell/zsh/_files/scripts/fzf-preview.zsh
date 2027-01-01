#!/usr/bin/env zsh

emulate -L zsh

(($# == 2)) || exit 2
[[ -n $2 ]] || exit 0

readonly MODE=$1 FILE=$2

readonly -a NAMES=(
  '.env*' '.ssh/*' 'ssh/*' 'id_*' '.aws/*' '.kube/*' 'gnupg/*' '.gnupg/*'
  'secrets/*' 'nix-secrets/*' 'nix-secrets.d/*' 'nix-secrets-for-users*/*' 'sops/*' auth.json
  docker/config.json .docker/config.json gh/hosts.yml
  npmrc .npmrc pnpm/rc 'rclone/*' rclone.conf 'gws/*'
  .netrc .pypirc .git-credentials
)
readonly -a ENDINGS=(
  '*.sops.*' '*.key' '*.pem' '*.age' '*.enc' '*.p12' '*.pfx' '*.gpg' '*.pgp' '*.asc'
)

for name in "${FILE:a}" "${FILE:A}"; do
  for pattern in '*/'$^NAMES $ENDINGS; do
    [[ ${(L)name} != ${~pattern} ]] || exit 0
  done
done

if [[ $MODE == diff ]]; then
  command git --no-pager diff --no-ext-diff --color=always -- \
    ":(literal)$FILE" ':(top,exclude,icase)'{,'*/'}$^NAMES \
    ':(top,exclude,icase)'$^ENDINGS 2>/dev/null
elif [[ -d $FILE ]]; then
  command eza --tree --level=2 --color=always --icons=auto -- "$FILE"
elif [[ -f $FILE ]]; then
  command bat --paging=never --color=always --line-range :500 -- "$FILE"
fi
