{ lib, ... }:
let
  sh = lines: "!f(){ " + lib.concatStringsSep " " lines + " }; f";
  fail = msg: "{ echo '${msg}' >&2; return 1; }";
  ask = q: ''printf "${q} [y/N] "; read a; [ "$a" = y ] || return 1;'';
  requireIdle = ''for n in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer; do [ -e "$(git rev-parse --git-path $n)" ] && ${fail "operation in progress"}; done;'';
  requireUnpublished = ''u=$(git rev-parse -q --verify @{upstream} 2>/dev/null); { [ -n "$u" ] && git merge-base --is-ancestor HEAD "$u" || [ -n "$(git branch -r --contains HEAD)" ]; } && ${fail "last commit is already published"};'';
  setMainRef = "m=$(git main-ref) || return;";
in
{
  git.aliases.homeManager.programs.git.settings.alias = {
    a = "add";
    aa = "add -A";
    abort = ''
      !f() {
        d=$(git rev-parse --git-dir) || return
        case "''${1:-abort}" in
          abort | continue) a="''${1:-abort}" ;;
          *) echo 'usage: git abort [continue]' >&2; return 2 ;;
        esac
        if [ -e "$d/CHERRY_PICK_HEAD" ]; then
          o=cherry-pick
        elif [ -e "$d/REVERT_HEAD" ]; then
          o=revert
        elif [ -s "$d/sequencer/todo" ]; then
          case "$(sed -n '1s/ .*//p' "$d/sequencer/todo")" in
            pick) o=cherry-pick ;;
            revert) o=revert ;;
            *) echo 'unknown sequencer operation' >&2; return 1 ;;
          esac
        elif [ -e "$d/rebase-apply/applying" ]; then
          o=am
        elif [ -e "$d/rebase-apply" ] || [ -e "$d/rebase-merge" ]; then
          o=rebase
        elif [ -e "$d/MERGE_HEAD" ]; then
          o=merge
        else
          echo 'nothing in progress' >&2
          return 1
        fi
        git "$o" "--$a"
      }; f'';
    ahead = "log --oneline @{upstream}..HEAD";
    aliases = "config --get-regexp '^alias\\.'";
    amend = "commit --amend";
    amendno = "commit --amend --no-edit";
    ap = "add --patch";
    au = "add --update";
    back = "switch -";
    backup = ''!r=refs/backup/$(date +%Y%m%d-%H%M%S)-$$; git update-ref $r HEAD "" && echo $r'';
    backups = "for-each-ref --sort=-refname --format='%(refname:short) %(objectname:short) %(subject)' refs/backup/";
    base = ''!f(){ b=$(git main-ref) || return; git merge-base HEAD "$b"; }; f'';
    behind = "log --oneline HEAD..@{upstream}";
    br = "branch";
    bra = "branch --all";
    bv = "branch -vv";
    changes = ''!f(){ b=$(git main-ref) || return; git log --oneline "$b..HEAD" "$@"; }; f'';
    ci = "commit";
    cm = "commit --message";
    wip = "commit -m 'WIP'";
    co = "checkout";
    conflicts = "diff --name-only --diff-filter=U";
    continue = "!git abort continue";
    current = "branch --show-current";
    dc = "diff --cached";
    dcheck = "diff --check";
    dcs = "diff --cached --stat";
    default = ''!f(){ b=$(git main) || return; git switch "$b"; }; f'';
    df = "diff";
    ds = "diff --stat";
    dt = "difftool";
    dw = "diff --word-diff=color";
    fa = "fetch --all --prune";
    fixup = "commit --fixup";
    hashformat = "rev-parse --show-object-format";
    head = "rev-parse --short HEAD";
    init256 = "init --object-format=sha256";
    la = "log --graph --oneline --decorate --all";
    last = "show --stat HEAD";
    lg = "log --graph --pretty=format:'%C(auto)%h%d %s %C(dim)%an, %ar' --abbrev-commit";
    ll = "log --oneline --decorate";
    main-ref = ''
      !f() {
        head=$(git symbolic-ref -q refs/remotes/origin/HEAD)
        preferred=$(git config --get init.defaultBranch)
        for ref in "$head" refs/remotes/origin/main refs/remotes/origin/master \
          "refs/heads/$preferred" refs/heads/main refs/heads/master refs/heads/trunk; do
          [ -n "$ref" ] && git show-ref -q --verify "$ref" || continue
          printf '%s\n' "$ref"
          return
        done
        echo 'cannot determine the default branch' >&2
        return 1
      }; f'';
    main = ''
      !f() {
        ref=$(git main-ref) || return
        branch=''${ref#refs/remotes/origin/}
        printf '%s\n' "''${branch#refs/heads/}"
      }; f'';
    mt = "mergetool";
    please = "push --force-with-lease --force-if-includes";
    ra = "rebase --abort";
    rc = "rebase --continue";
    recent = "branch --sort=-committerdate";
    review = ''!f(){ b=$(git main-ref) || return; git diff "$b...HEAD" "$@"; }; f'';
    reword = "commit --fixup=reword:HEAD";
    ri = "rebase --interactive";
    rl = "reflog --date=relative";
    root = "rev-parse --show-toplevel";
    rs = "rebase --skip";
    saved = "stash list";
    st = "status --short --branch";
    stashshow = "stash show --patch";
    sw = "switch";
    swc = "switch --create";
    undo = ''
      !f() {
        if [ "$1" != -f ]; then
          ${requireUnpublished}
        fi
        git backup && git reset --soft HEAD~1
      }; f'';
    unstage = "restore --staged";
    unstagep = "restore --staged --patch";
    upstream = "rev-parse --abbrev-ref --symbolic-full-name @{upstream}";
    who = "shortlog --summary --numbered HEAD";
    wt = "worktree";
    wta = "worktree add";
    wtl = "worktree list";
    wtp = "worktree prune --dry-run";
    wtr = "worktree remove";

    ignored = "status --ignored";
    untracked = "ls-files --others --exclude-standard";
    discard = "restore --";
    forget = "rm --cached --";
    files = "show --pretty= --name-status";

    swm = "default";
    contains = "branch -a --contains";
    tags = "tag -l";
    lasttag = "describe --tags --abbrev=0";

    empty = "commit --allow-empty -m";
    cp = "cherry-pick";
    search = "log --oneline -S";
    hist = "log -p --follow --";
    bl = "blame -w -C -C -C";
    gg = "grep -n --break --heading";
    alastweek = "shortlog --summary --numbered --email --no-merges --since='2 weeks ago' --until='1 week ago' HEAD";
    standup = sh [
      ''git log --all --no-merges --author="$(git config user.email)" --since="''${1:-yesterday}" --pretty=tformat:'%C(auto)%h %C(dim)%ar%C(reset) %s%d';''
    ];
    churn = sh [
      ''git log --format= --name-only "$@" | grep . | sort | uniq -c | sort -rn | head -20;''
    ];

    sync = "pull --rebase --autostash --prune";
    unpushed = "log --branches --not --remotes --oneline --decorate";

    stash-all = "stash push --no-keep-index --include-untracked";
    snapshot = sh [
      ''s=$(git stash create) && [ -n "$s" ] || ${fail "nothing to snapshot"};''
      ''git stash store -m "snapshot $(date +%Y%m%d-%H%M%S)" "$s" && echo "$s";''
    ];

    sm = "submodule";
    sma = "submodule add";
    sms = "submodule status --recursive";
    smsync = "submodule sync --recursive";
    smu = "submodule update --init --recursive";

    swf = sh [
      "b=$(git for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads refs/remotes/origin"
      "| sed 's,^origin/,,' | grep -vx -e HEAD -e origin | awk '!s[$0]++' | fzf) && git switch \"$b\";"
    ];
    fadd = sh [
      "git ls-files -z -m -o --exclude-standard | fzf -m --read0 --print0 | xargs -0 git add --;"
    ];
    flog = sh [
      ''git log --oneline --color=always "$@" | fzf --ansi --no-sort --preview 'git show --color=always {1}' | cut -d" " -f1;''
    ];
    sf = sh [
      ''s=$(git stash list | fzf --delimiter : --preview 'git stash show -p --color=always {1}') && git stash apply "''${s%%:*}";''
    ];

    rbm = sh [
      "m=$(git main) || return;"
      ''git fetch origin "$m" && git rebase "origin/$m";''
    ];
    squash = sh [
      requireIdle
      "git diff --cached --quiet HEAD -- || ${fail "staged changes would be included; unstage them first"};"
      setMainRef
      ''b=$(git merge-base HEAD "$m") || return; [ "$(git rev-list --count "$b"..HEAD)" -gt 1 ] || ${fail "nothing to squash"};''
      ''git log --oneline "$b"..HEAD; ${ask "Squash these commits into one?"}''
      ''git backup && s=$(git log --reverse --format=%s "$b"..HEAD) && git reset --soft "$b" && git commit -e -m "$s";''
    ];
    gone = sh [
      "g=$(git for-each-ref --format='%(if)%(worktreepath)%(then)%(else)%(refname:lstrip=2) %(upstream:track)%(end)' refs/heads"
      ''| awk -v k="$(git main 2>/dev/null)" '$2=="[gone]" && $1!=k && $1!="main" && $1!="master" {print $1}');''
      ''[ -n "$g" ] || ${fail "no branches with a gone upstream"};''
      ''echo "$g"; ${ask "Delete these branches?"}''
      ''echo "$g" | xargs git branch -d "$@" --;''
    ];
    land = sh [
      requireIdle
      "b=$(git symbolic-ref -q --short HEAD) || ${fail "HEAD is detached"};"
      "m=$(git main) || return;"
      ''[ "$b" != "$m" ] || ${fail "already on the default branch"};''
      ''git log --oneline "$m".."$b"; ${ask "Merge $b into $m and delete $b?"}''
      ''git switch "$m" && git merge "$@" "$b" && git branch -d "$b";''
    ];

    oops = sh [
      "git rev-parse -q --verify HEAD >/dev/null || ${fail "no commit to amend"};"
      requireIdle
      requireUnpublished
      "git diff --quiet HEAD && ${fail "no tracked changes to amend"};"
      "git log -1 --oneline; git diff HEAD --stat; ${ask "Amend the last commit?"}"
      "git commit -a --amend --no-edit;"
    ];
    undo-push = sh [
      requireIdle
      "git diff --quiet --diff-filter=U -- || ${fail "index has unresolved conflicts"};"
      "b=$(git symbolic-ref -q --short HEAD) || ${fail "HEAD is detached"};"
      ''case $b in main|master|"$(git main 2>/dev/null)") [ "$1" = -f ] || ${fail "refusing the default branch; use -f"};; esac;''
      "if p=$(git rev-parse --abbrev-ref --symbolic-full-name @{push} 2>/dev/null); then m=\${p%%/*}; rb=\${p#*/}; else m=origin; rb=$b; fi;"
      "o=$(git rev-parse --verify HEAD); q=$(git rev-parse --verify HEAD^) || return;"
      "git log -1 --oneline; ${ask "Force-push the parent of HEAD to $m/$rb?"}"
      ''git push --no-follow-tags --force-with-lease="refs/heads/$rb:$o" "$m" "$q:refs/heads/$rb" && git reset --soft "$q";''
    ];
    retag = sh [
      ''tag=$1; ref=refs/tags/$tag; git check-ref-format "$ref" && oldSha=$(git rev-parse --verify "$ref") || return;''
      ''git log -1 --oneline "$oldSha"; echo to:; git log -1 --oneline; ${ask "Force-push $tag to origin?"}''
      ''backupRef=refs/backup/retag/$(date +%Y%m%d-%H%M%S)-$$/$tag; git update-ref "$backupRef" "$oldSha" "" || return; echo "$tag was $oldSha (saved as $backupRef)";''
      ''if [ "$(git cat-file -t "$oldSha")" = tag ]; then git for-each-ref --format='%(contents:subject)%0a%0a%(contents:body)' "$ref" | git tag -f -a -F - -- "$tag" HEAD;''
      ''else git tag -f -- "$tag" HEAD; fi || return;''
      ''newSha=$(git rev-parse --verify "$ref") || return;''
      ''git push --no-follow-tags --force-with-lease="$ref:$oldSha" origin "$newSha:$ref" || { git update-ref "$ref" "$oldSha" "$newSha" || ${fail "push failed; could not restore the tag"}; ${fail "push failed; tag restored"}; };''
    ];

    cpbr = sh [
      ''b=$(git symbolic-ref -q --short HEAD) || ${fail "HEAD is detached"}; printf %s "$b" | pbcopy && echo "$b";''
    ];
    cpsha = sh [
      ''r=$(git rev-parse --short "''${1:-HEAD}") && printf %s "$r" | pbcopy && echo "$r";''
    ];
  };
}
