# Global OpenCode instructions

- Ponytail is the default coding style. Load the `ponytail` skill on coding
  tasks: the smallest change that fully solves the task, no unrequested
  abstraction or options.
- Installed skill sources live in `~/.config/opencode/skills-vendor/`.
- Inside `~/nixos-btw`, load the `nixos-btw` project skill and follow its
  policy. That project requires Ponytail on every coding task.
- When a task matches a skill in the available list, load it with the `skill`
  tool before acting. Do not load UI/design, desktop-automation, or spec-kit
  skills unless the task is actually about those areas.
- Tool-backed skills: `uv`, `python3`, and `pnpm` are installed. `specify` and
  `graphify` are at `~/.local/bin/`; use the full path or add that directory to
  PATH when a skill needs them.
