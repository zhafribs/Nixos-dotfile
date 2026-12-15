---
description: Verify the repo on this host without switching
agent: maintenance
---

Verify `~/nixos-btw` for the current host (`current-host`, or `bash activate.sh --detect` if unclear) without editing files unless the user asks. Read `handoff.md` for the verification commands, run the relevant `nix eval`, `nix build --no-link`, `nix flake check --no-build`, and lint checks, and report what passed or failed.

Do not run `activate.sh`, `nixos-rebuild`, `sudo`, or `git push`.
