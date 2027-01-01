{ lib, ... }:
{
  langs.python = {
    treesitterParsers = "python";
    cache.home = [ ".local/share/uv" ];
    persist.home = [ ".local/state/python" ];
    backupExcludes.home = [ ".local/state/python/history*" ];

    homeManager =
      {
        config,
        pkgs,
        zshHelpers,
        ...
      }:
      {
        home = {
          packages = [
            pkgs.python3
            pkgs.pyright
            pkgs.python3Packages.debugpy
            (zshHelpers.completion "uvx" "${lib.getExe' config.programs.uv.package "uvx"} --generate-shell-completion zsh")
          ];
          shellAliases.python = "python3";
          sessionPath = [ "${config.xdg.dataHome}/uv/bin" ];
          sessionVariables = {
            PIP_CACHE_DIR = "${config.xdg.cacheHome}/pip";
            PIP_CONFIG_FILE = "${config.xdg.configHome}/pip/pip.conf";
            PYTHONUNBUFFERED = "1";
            PYTHONUTF8 = "1";
            PYTHON_HISTORY = "${config.xdg.stateHome}/python/history";
            PYTHONPYCACHEPREFIX = "${config.xdg.cacheHome}/python";
            PYTHONUSERBASE = "${config.xdg.dataHome}/python";
            RUFF_CACHE_DIR = "${config.xdg.cacheHome}/ruff";
            UV_TOOL_BIN_DIR = "${config.xdg.dataHome}/uv/bin";
          };
        };
        xdg = {
          configFile."pip/pip.conf".text = ''
            [global]
            disable-pip-version-check = true
            timeout = 30
            require-virtualenv = true
          '';
          stateFile."python/.keep".text = "";
        };
        programs = {
          uv = {
            enable = true;
            settings = {
              exclude-newer = "3 days";
              python-preference = "only-system";
              python-downloads = "never";
            };
          };
          ruff = {
            enable = true;
            settings = {
              line-length = 80;
              format.line-ending = "lf";
              lint.select = [
                "E"
                "F"
                "W"
                "B"
                "I"
                "UP"
              ];
            };
          };
        };
      };
  };
}
