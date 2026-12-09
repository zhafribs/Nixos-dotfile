# OpenCode: install the app, config, skills, and global instructions via HM.
#
# The actual skill repositories are cloned by scripts/opencode-skills.sh
# --vendor-only; Home Manager symlinks the curated skill folders from that
# vendor directory into ~/.config/opencode/skills.
{
  config,
  lib,
  ...
}: let
  manifest = builtins.fromJSON (builtins.readFile ../scripts/opencode-skills.json);
  vendor = "${config.home.homeDirectory}/.config/opencode/skills-vendor";

  skills = builtins.listToAttrs (
    map (rel: {
      name = baseNameOf rel;
      value = "${vendor}/${rel}";
    })
    manifest.skills
  );
in {
  programs.opencode = {
    enable = true;

    settings = {
      plugins = ["@dietrichgebert/ponytail"];

      mcp.servers = {
        gitmcp = {
          type = "remote";
          url = "https://gitmcp.io/docs";
        };
        context7 = {
          type = "remote";
          url = "https://mcp.context7.com/mcp";
        };
        # Keyless tier: scrape, search and parse. Crawl/map/agent need a key.
        firecrawl = {
          type = "remote";
          url = "https://mcp.firecrawl.dev/v2/mcp";
        };
      };
    };

    inherit skills;
    context = ./opencode-AGENTS.md;
  };

  # OpenCode prefers opencode.jsonc over HM's opencode.json. Move an old
  # hand-written .jsonc aside once so the declarative config takes effect.
  home.activation.opencodeLegacyConfig = lib.hm.dag.entryBefore ["linkGeneration"] ''
    if [ -f "$HOME/.config/opencode/opencode.jsonc" ] && [ ! -f "$HOME/.config/opencode/opencode.jsonc.hm-backup" ]; then
      mv "$HOME/.config/opencode/opencode.jsonc" "$HOME/.config/opencode/opencode.jsonc.hm-backup"
    fi
  '';
}
