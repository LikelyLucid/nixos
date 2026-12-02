{ ... }:
{
  homeManager.modules.desktop.home.file = {
    ".agents/skills/browse/SKILL.md".source = ./browse/SKILL.md;
    ".claude/skills/browse/SKILL.md".source = ./browse/SKILL.md;
    ".config/opencode/skills/browse/SKILL.md".source = ./browse/SKILL.md;
    ".pi/agent/skills/browse/SKILL.md".source = ./browse/SKILL.md;
  };

  homeManager.modules.agent-server.home.file = {
    ".agents/skills/browse/SKILL.md".source = ./browse/SKILL.md;
    ".claude/skills/browse/SKILL.md".source = ./browse/SKILL.md;
    ".config/opencode/skills/browse/SKILL.md".source = ./browse/SKILL.md;
    ".local/state/agent-proxy/pi/skills/browse/SKILL.md".source = ./browse/SKILL.md;
  };
}
