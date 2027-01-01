{ lib, ... }:
let
  apiKeyNames = [
    "context7"
    "designmd"
    "exa"
  ];
in
{
  ai.mcp = {
    userSecrets = map (name: "api_keys/${name}") apiKeyNames;

    homeManager =
      { osConfig, pkgs, ... }:
      let
        npxCmd = name: version: ''
          export PATH=${lib.makeBinPath [ pkgs.nodejs ]}:$PATH
          exec npx -y --prefix=${pkgs.emptyDirectory} ${name}@${version} "$@"
        '';

        withApiKey =
          name:
          {
            variable,
            command,
          }:
          let
            keyFile = lib.escapeShellArg osConfig.security.nix-secrets.secrets."api_keys/${name}".path;
          in
          toString (
            pkgs.writeShellScript name ''
              if [[ -r ${keyFile} ]] && ${variable}=$(< ${keyFile}) && [[ -n ''$${variable} ]]; then
                export ${variable}
              else
                echo "The ${name} API key is missing or unreadable." >&2
                exit 1
              fi
              ${command}
            ''
          );

        chrome =
          if pkgs.stdenv.hostPlatform.isDarwin then
            "${osConfig.homebrew.caskArgs.appdir}/Google Chrome.app/Contents/MacOS/Google Chrome"
          else
            lib.getExe pkgs.google-chrome;

        keyedServers = {
          context7 = {
            variable = "CONTEXT7_API_KEY";
            command = ''exec ${lib.getExe pkgs.context7-mcp} "$@"'';
          };
          designmd = {
            variable = "DESIGNMD_API_KEY";
            command = npxCmd "designmd-mcp" "0.2.1";
          };
          exa = {
            variable = "EXA_API_KEY";
            command = npxCmd "exa-mcp-server" "3.7.0";
          };
        };
      in
      {
        programs.mcp = {
          enable = true;
          servers = {
            chrome-devtools = {
              command = toString (
                pkgs.writeShellScript "chrome-devtools-mcp" (npxCmd "chrome-devtools-mcp" "1.17.0")
              );
              args = [
                "--executablePath=${chrome}"
                "--headless"
                "--isolated"
                "--no-performance-crux"
                "--no-usage-statistics"
              ];
              env.CHROME_DEVTOOLS_MCP_NO_UPDATE_CHECKS = "1";
            };
            grep-app.url = "https://mcp.grep.app";
          }
          // lib.mapAttrs (name: server: { command = withApiKey name server; }) keyedServers;
        };
      };
  };
}
