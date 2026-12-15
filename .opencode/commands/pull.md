---
description: Pull from origin without switching the system
agent: maintenance
---

In `~/nixos-btw`, run `git status` and `git pull --ff-only`. If it fails because of local changes or divergence, inspect the cause and fix it minimally without destructive git commands; do not reset or discard the user's work.

If `flake.lock` changed, run `nix flake check --no-build` and evaluate/build the affected hosts. Update `handoff.md` if the documented state changed.

Do not run `activate.sh`, `nixos-rebuild`, `sudo`, or `git push`. Finish by telling the user to run `rebuild` to switch.
