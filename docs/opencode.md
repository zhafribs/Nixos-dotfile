# OpenCode integrations

Skill installation, maintenance agents, and repository commands.

See also: [Operations](operations.md) · [Architecture](ARCHITECTURE.md).

## OpenCode integrations

OpenCode is managed declaratively by Home Manager in `home/opencode.nix`.

### Maintenance agent

A project-local maintenance agent lives in `.opencode/agents/maintenance.md`, with
commands in `.opencode/commands/`. Use it from OpenCode inside `~/nixos-btw`:

- `/fix [description or log path]` — diagnose and fix the last failed
  `rebuild`/`update`, verify, and update `handoff.md`
- `/update` — update pinned packages and flake inputs, fix build errors, but do
  not switch the system
- `/pull` — pull with `git pull --ff-only`, fix minimal issues, verify without
  switching, then tell you to run `rebuild`
- `/push` — run pre-push checks, commit by logical change, and push
- `/verify` — run the verification checks without changing files
- `fix` in fish — open the maintenance agent with
  `~/.cache/nixos-btw/last-failure.log`

`rebuild`, `update`, `pull`, and `push` save their output to
`~/.cache/nixos-btw/last.log` and keep the failed output in
`last-failure.log`; the agent reads errors selectively instead of loading the
whole log. The agent is denied `sudo`, `activate.sh`, `nixos-rebuild`,
`scripts/repo/git-sync.sh`, and destructive commands; it runs
`git add`/`commit`/`push` only when the task asks for it, after verification
passes. Switching stays manual. Pick a strong model with `/model` for hard
NixOS failures.

- **Config** — `~/.config/opencode/opencode.json`.
- **Global instructions** — `~/.config/opencode/AGENTS.md`, generated from
  `home/opencode-AGENTS.md`.
- **Skills** — `~/.config/opencode/skills/<id>` symlinks to the curated
  vendor repos. The complete repos live in
  `~/.config/opencode/skills-vendor/`. The 16 skills that upstream marks
  user-invoked only are linked from `skills-vendor/.unhidden/`, a stripped
  copy that `scripts/repo/opencode-skills.sh --vendor-only` rewrites, so the model
  can pick them too. The module never inspects the vendor tree: the flake is
  evaluated in pure mode, where reading paths outside the store fails.
- **Ponytail** — `@dietrichgebert/ponytail` plugin.
- **MCP** — GitMCP (`https://gitmcp.io/docs`), Context7
  (`https://mcp.context7.com/mcp`), and Firecrawl
  (`https://mcp.firecrawl.dev/v2/mcp`; keyless scrape/search/parse), all remote.
- **Project policy** — `~/nixos-btw/.opencode/skills/nixos-btw` plus
  `~/nixos-btw/AGENTS.md` enforce the project workflow and skill policy.
- **Saved audit format** — `~/nixos-btw/.opencode/skills/kimi-audit` makes any
  model report read-only repo/system audits in the saved Kimi 3.1 Pro format:
  Audit scope, ranked findings with evidence/failure case/smallest fix, good
  protections, and explicitly unchecked areas.

Installed repos: Ponytail, Graphify, API Anything, GitHub Spec Kit,
Superpowers, UI UX Pro Max, Caveman, Understand Anything, Matt Pocock Skills,
Archify, Impeccable, Humanizer, Agent Desktop, Addy Osmani Agent Skills,
Cloudflare Security Audit, RTK, and ECC (curated portable skills only).

Superpowers and the other collections are installed as skills only, not as
always-on plugins, so they do not fight Ponytail's ruleset. The Matt Pocock
collection is installed in full (stable skills), but it is TypeScript and
issue-tracker heavy; use only the entries relevant to this repo from the
`AGENTS.md` skill table. ECC is a full harness; only its portable skills are
installed, not its agents, commands, hooks, or beta OpenCode adapter.

The skill list is checked in at `scripts/repo/opencode-skills.json`. Home Manager
owns the config and skill symlinks; `scripts/repo/opencode-skills.sh --vendor-only`
only clones/updates the vendor repos. `install.sh` and `activate.sh` call it
automatically.

Before changing this repo, the project `AGENTS.md` requires:

```bash
bash ~/nixos-btw/scripts/repo/opencode-skills.sh --check-vendor
```

If it fails, sync the vendor repos first:

```bash
bash ~/nixos-btw/scripts/repo/opencode-skills.sh --vendor-only
```

It only fails when a vendor repo or a project file is missing. A curated skill
that upstream deleted or renamed is reported as a `note:` and does not fail the
check, so an upstream update can never block this repo; drop that path from
`scripts/repo/opencode-skills.json` (or ask the agent to) to clear the note.

Re-sync the vendor repos:

```bash
bash ~/nixos-btw/scripts/repo/opencode-skills.sh --vendor-only
```

If an old hand-written `~/.config/opencode/opencode.jsonc` exists, Home Manager
moves it to `opencode.jsonc.hm-backup` on the first activation because
`.jsonc` takes precedence over the managed `opencode.json`.

`python3`, `uv`, and `pnpm` are in `modules/system/packages.nix` for the tool-backed
skills. The Spec Kit and Graphify CLIs install to `~/.local/bin/specify` and
`~/.local/bin/graphify`.
