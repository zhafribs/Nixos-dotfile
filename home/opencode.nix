# OpenCode: install the app, config, skills, and global instructions via HM.
#
# The actual skill repositories are cloned by scripts/repo/opencode-skills.sh
# --vendor-only; Home Manager symlinks the curated skill folders from that
# vendor directory into ~/.config/opencode/skills.
{
  config,
  lib,
  ...
}: let
  manifest = builtins.fromJSON (builtins.readFile ../scripts/repo/opencode-skills.json);
  vendor = "${config.home.homeDirectory}/.config/opencode/skills-vendor";

  # The flake is evaluated in pure mode, where readFile/pathExists on paths
  # outside the store are forbidden (pathExists just returns false). So decide
  # nothing from the filesystem here: link stable paths and let
  # scripts/repo/opencode-skills.sh fill them in at activation.
  #
  # Skills upstream hides with `disable-model-invocation: true` get a stripped
  # copy under .unhidden; every other skill links straight to the vendor tree.
  skillSource = rel:
    config.lib.file.mkOutOfStoreSymlink (
      if builtins.elem rel (manifest.unhide or [])
      then "${vendor}/.unhidden/${baseNameOf rel}"
      else "${vendor}/${rel}"
    );

  skills = builtins.listToAttrs (
    map (rel: {
      name = "opencode/skills/${baseNameOf rel}";
      value.source = skillSource rel;
    })
    manifest.skills
  );
in {
  # Not programs.opencode.skills: that writes a SKILL.md file for string
  # values, and its directory path goes through a sandboxed check the vendor
  # tree (outside the store) fails.
  xdg.configFile = skills;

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
