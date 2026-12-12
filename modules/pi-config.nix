{ ... }:
{
  homeManager.modules.common =
    { config, lib, ... }:
    let
      cfg = "${config.home.homeDirectory}/pi-config";
      links = [
        "AGENTS.md"
        "settings.json"
        "README.md"
        "mcp.json"
        "models.json"
        "extensions"
        "prompts"
      ];

      # Symlink pi-config files to ~/.pi/agent/
      # Pi auto-discovers extensions under ~/.pi/agent/extensions/
      # Using absolute paths so edits in ~/pi-config/ are live immediately
      link = name: {
        ".pi/agent/${name}".source = config.lib.file.mkOutOfStoreSymlink "${cfg}/${name}";
      };
    in
    {
      home.file = lib.mergeAttrsList (map link links) // {
        ".pi/agent/themes/midnight-glass.json".source = ./pi-midnight-glass-theme.json;
      };
    };
}
