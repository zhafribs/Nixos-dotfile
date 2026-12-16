---
name: nixos-btw
description: Use for any task in the ~/nixos-btw NixOS flake: hardware profiles, hosts, modules, activate.sh, and OpenCode skill setup. Enforces Ponytail and the project's verification workflow.
---

# NixOS flake project skill

This repository is a portable NixOS flake. `activate.sh` detects the CPU/GPU,
writes `hosts/<profile>/profile.nix`, and builds `#<profile>`.

## Before changing anything

Run `bash scripts/repo/opencode-skills.sh --check-vendor`. If it fails, run
`bash scripts/repo/opencode-skills.sh --vendor-only` and reload OpenCode before
editing.

## Always

- Ponytail mode: the smallest complete change. No unrequested abstraction,
  options, config, or dependencies.
- Load the relevant skill before acting:
  - `brainstorming` before creative work
  - `writing-plans` for multi-step work
  - `systematic-debugging` or `diagnosing-bugs` for bugs
  - `verification-before-completion` before claiming success
  - `ponytail-review` or `code-review` before finishing
  - `security-audit` / `security-and-hardening` for security work
  - `documentation-and-adrs` / `humanizer` for docs
  - `graphify` or `understand` for codebase understanding
  - `archify` for diagrams
  - `impeccable` / `ui-ux-pro-max` only for UI work
- Read `README.md`, `modules/hardware/`, `profiles/`, and the target host
  before changing hardware logic.

## Verify

- `nix eval .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath`
- `nix flake show`
- `bash -n` for scripts
- Do not touch hardware UUIDs without confirmation and a backup.
