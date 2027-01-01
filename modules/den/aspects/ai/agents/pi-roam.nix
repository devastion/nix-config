{ ai, ... }:
{
  ai.pi-roam = {
    includes = [ ai.agents ];
    homebrewCasks = [ "pi-roam" ];
    homeManager =
      { agentConfig, config, ... }:
      {
        xdg.configFile = {
          "pi/AGENTS.md".text = agentConfig.fullContext;
          "pi/mcp.json".source = config.xdg.configFile."mcp/mcp.json".source;
        };
      };
  };
}
