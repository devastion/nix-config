{
  shell.bash = {
    persist.home = [ ".local/state/bash" ];
    backupExcludes.home = [ ".local/state/bash/history*" ];

    provides.to-hosts.os.environment.pathsToLink = [ "/share/bash-completion" ];

    homeManager =
      { config, ... }:
      {
        programs.bash = {
          enable = true;
          historyFile = "\${XDG_STATE_HOME:-$HOME/.local/state}/bash/history";
          historySize = 100000;
          historyFileSize = 100000;
          historyControl = [
            "ignoreboth"
            "erasedups"
          ];
          historyIgnore = config.programs.zsh.history.ignorePatterns;
          shellAliases = {
            v = "$EDITOR";
            ".." = "cd ..";
            "..." = "cd ../..";
            "...." = "cd ../../..";
          };
        };
      };
  };
}
