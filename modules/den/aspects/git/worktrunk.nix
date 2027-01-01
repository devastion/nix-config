{
  git.worktrunk = {
    persist.home = [
      ".config/worktrunk"
      ".local/share/worktrunk"
    ];

    homeManager =
      {
        config,
        lib,
        zshHelpers,
        ...
      }:
      let
        pi = config.programs.pi-coding-agent;
      in
      {
        programs.worktrunk = {
          enable = true;
          enableZshIntegration = false;
          settings = {
            worktree-path = "${config.xdg.dataHome}/worktrunk/worktrees/{% if owner %}{{ owner }}/{% endif %}{{ repo }}/{{ branch | sanitize }}";
            skip-shell-integration-prompt = true;
            skip-commit-generation-prompt = true;
            list.summary = lib.mkIf pi.enable true;
            aliases = {
              up = ''
                git fetch --all --prune; wt step for-each -- sh -c '
                  git rev-parse --verify -q @{u} >/dev/null || exit 0
                  g=$(git rev-parse --git-dir)
                  rebasing() { test -d "$g/rebase-merge" || test -d "$g/rebase-apply"; }
                  rebasing && exit 0
                  git diff --quiet HEAD || { git merge --ff-only --no-autostash @{u}; exit 0; }
                  git rebase @{u} --no-autostash || { rebasing || exit 0; git rebase --abort; }
                '
              '';
            };
            post-start.copy = "wt step copy-ignored --require-include";
            commit = lib.mkIf pi.enable {
              generation = {
                command = "${lib.getExe pi.package} -p --no-session --no-tools --no-extensions --no-skills --no-prompt-templates --no-context-files --model anthropic/claude-haiku-5-5 --thinking off";
                template-append = ''
                  - Follow the repository's commit convention if recent commits show one
                  - Otherwise use an imperative, sentence-case subject without a type prefix or trailing period
                  - Add a body only when the reason is not obvious
                  - Do not add AI or co-author trailers
                '';
              };
            };
          };
        };
        programs.zsh.initContent = zshHelpers.init "worktrunk" "${lib.getExe config.programs.worktrunk.package} config shell init zsh";
      };
  };
}
