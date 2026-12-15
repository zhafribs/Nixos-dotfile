# OpenCode: install the app, config, skills, and global instructions via HM.
#
# The actual skill repositories are cloned by scripts/opencode-skills.sh
# --vendor-only; Home Manager symlinks the curated skill folders from that
# vendor directory into ~/.config/opencode/skills.
{
  config,
  lib,
  pkgs,
  ...
}: let
  manifest = builtins.fromJSON (builtins.readFile ../scripts/opencode-skills.json);
  vendor = "${config.home.homeDirectory}/.config/opencode/skills-vendor";

  # Upstream marks some skills user-invoked only (`disable-model-invocation:
  # true`), which also hides them from the model here. Copy those without the
  # line so the model can pick them too. Others stay live symlinks.
  skillSource = rel: let
    src = /. + "${vendor}/${rel}";
  in
    if lib.hasInfix "disable-model-invocation: true" (builtins.readFile "${vendor}/${rel}/SKILL.md")
    then
      pkgs.runCommandLocal "skill-${baseNameOf rel}" {} ''
        cp -r ${src} $out
        chmod -R u+w $out
        sed -i '/^disable-model-invocation: true/d' $out/SKILL.md
      ''
    else config.lib.file.mkOutOfStoreSymlink "${src}";

  # Symlink each curated skill to its vendor directory: live, so updating the
  # repos needs no rebuild. A skill removed upstream is skipped instead of
  # failing the build.
  skills = builtins.listToAttrs (
    map (rel: {
      name = "opencode/skills/${baseNameOf rel}";
      value.source = skillSource rel;
    })
    (builtins.filter (rel: builtins.pathExists "${vendor}/${rel}/SKILL.md") manifest.skills)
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
