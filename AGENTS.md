# Project instructions — NixOS flake (`~/nixos-btw`)

## Start here

Before doing anything in a fresh session, read `handoff.md` at the repo root.
It holds the current state, recent decisions and pending checks. `README.md`
and `docs/ARCHITECTURE.md` are background.

Keep `handoff.md` live-state only: current state, active investigations, and
genuinely unchecked items. Do not append resolved history; put durable details
in `docs/` or rely on git history, and compact the file when it grows.

## Before changing anything

Run this preflight first:

```bash
bash scripts/repo/opencode-skills.sh --check-vendor
```

If it exits non-zero, install the skills and reload OpenCode before editing:

```bash
bash scripts/repo/opencode-skills.sh --vendor-only
```

Then continue. Do not change this repo with the skill collection missing.

## Mandatory skill policy

Ponytail is the default coding style for this repository. On every coding task,
use the `ponytail` skill (installed as an always-on OpenCode plugin): the
smallest change that fully solves the task, no unrequested abstraction,
options, config, or dependencies.

Load the relevant installed skill before acting:

| Task | Skills |
| --- | --- |
| Plan / design | `brainstorming`, `writing-plans`; `grilling` to stress-test, `codebase-design`/`domain-modeling` for module/domain docs |
| Debug a bug | `systematic-debugging` or `diagnosing-bugs`; `investigate-first` for ambiguous/intermittent failures |
| Implement | `implement` (hidden; load by ID), `surgical-patch`; `tdd` only when the repo has tests |
| Verify before claiming done | `verification-before-completion` |
| Review | `ponytail-review`, `code-review`, `requesting-code-review` |
| Repo/system audit report | `kimi-audit` for the saved Kimi 3.1 Pro report format |
| Security | `security-audit` for audits, `security-and-hardening` for changes, `security-review` for a checklist |
| Docs | `documentation-and-adrs`, `humanizer`, `living-docs-governance`; `writing-for-agents` for AGENTS/skills |
| Handoff / research | `handoff` (hidden) to compact a session; `research` for external docs/API facts |
| Git / commits | `git-workflow`, `conventional-commit-review` |
| MCP config | `mcp-dependency-review` before approving MCP servers |
| Skills | `skill-scout` before creating a skill |
| Understand the codebase | `graphify` or `understand` when it is worth the setup |
| Diagrams | `archify` |
| UI/design (only for UI work) | `impeccable`, `ui-ux-pro-max` |
| Web research / scrape | Firecrawl MCP (keyless scrape/search/parse); `api-anything` for site APIs |
| Desktop GUI automation | `agent-desktop` (needs its CLI) |

Do not load UI/design, desktop-automation, or spec-kit skills for ordinary NixOS
work. Do not load a skill just because it exists.

The Matt Pocock collection is installed in full (stable skills). It is
TypeScript/React/issue-tracker/PR/TDD oriented; for this repo use only the rows
above. The upstream `in-progress` folder stays unsymlinked.

ECC is a full Claude Code harness (72 agents, 99 commands, 328 skills, hooks).
Only its portable skills listed above are installed; its OpenCode adapter is
beta and is not used.

### Hidden / on-demand skills

Every curated skill is registered and visible to the model — including the 16
that upstream ships with `disable-model-invocation: true` (`implement`,
`to-spec`, `triage`, `handoff`, …). That flag is dropped in the copy under
`skills-vendor/.unhidden/` that `scripts/repo/opencode-skills.sh --vendor-only`
refreshes at activation, and `home/opencode.nix` links that copy. The model
picks them like any other skill; the user does not have to name them. The list
lives under `"unhide"` in `scripts/repo/opencode-skills.json`; the script prints a
note when upstream hides a new skill that needs adding there. If a required
skill is not registered, read its `SKILL.md` under
`~/.config/opencode/skills-vendor/` and follow it; ask before changing the
OpenCode config.

### Tool-backed skills

- `graphify` uses `uv` (installed) and `~/.local/bin/graphify`.
- `understand` uses `node` and `pnpm` (installed).
- `ui-ux-pro-max` uses `python3` (installed).
- `impeccable` and `archify` use their bundled scripts with `node`.
- `api-anything` uses `npx`.
- `agent-desktop` needs its CLI; ask before installing it.
- Spec Kit CLI: `~/.local/bin/specify`; docs in
  `~/.config/opencode/skills-vendor/spec-kit/docs/integrations/opencode.md`.
  Do not run `specify init --here --force` in this repo without confirmation.

## Project workflow

- Read `README.md`, `modules/hardware/`, `profiles/`, and the target
  `hosts/<name>/` before changing hardware logic.
- Keep hardware variation in `profiles/` and `my.hardware` options, not in the
  desktop modules.
- After Nix changes, evaluate every affected host:
  `nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`,
  plus `nix flake show`.
- Before claiming done, run `nix fmt` and `nix flake check --no-build`.
  Lint with `nix run nixpkgs#statix -- check .`.
- After shell changes, run `bash -n`.
- Run the installer/boot/runtime regression suite with `bash tests/run.sh`.
- Never regenerate or delete `hosts/<name>/hardware-configuration.nix` without
  confirming the current disk and keeping a backup. Disk UUIDs are destructive.
- Rebuild with `bash ~/nixos-btw/activate.sh`; it detects the matching host and
  refuses to switch a host whose disk UUIDs do not match.
- Report what was verified and what was not.
- When the user asks to commit or push, run `git add`, `git commit`, and
  `git push` yourself after verification passes. Split changes by logical
  change, follow `CONTRIBUTING.md` commit style, never stage secrets, and
  report the commits and push result.

## Privileged actions and password prompts

Some work needs root through `pkexec` (Noctalia's polkit agent opens the
password window) or `sudo`. Before invoking either, tell the user in plain
text:

1. which privileged command will run,
2. why it is needed and which part of the work it serves,
3. that a password prompt will appear for that purpose,

then wait for the user's explicit approval before running it. Ask per privileged
purpose instead of bundling unrelated steps. Example: "The rebuild will run
`nixos-rebuild switch` through `pkexec`; this will open a polkit password
prompt — allow it?" The user enters the password in the polkit window; never
ask for or handle the password in chat. Use `pkexec` for the polkit window;
plain `sudo` cannot prompt from the non-interactive shell.

## Installed skill sources

- Vendor clones: `~/.config/opencode/skills-vendor/`
- OpenCode config: `~/.config/opencode/opencode.json` (Home Manager owns it;
  an old `opencode.jsonc` is moved aside once)
- Sync vendor repo skills: `bash ~/nixos-btw/scripts/repo/opencode-skills.sh --vendor-only`
- Ponytail plugin: `@dietrichgebert/ponytail`
