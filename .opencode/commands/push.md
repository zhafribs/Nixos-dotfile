---
description: Pre-push checks, commit by logical change, and push
agent: maintenance
---

In `~/nixos-btw`, inspect `git status --short` and `git diff --stat` (use `git diff` as needed). Run `nix fmt`.

If Nix, module, home, or script files changed, run the relevant non-switching verification: `nix eval` and `nix build --no-link` for the affected hosts (both for shared changes), `nix flake check --no-build`, `statix check .`, `deadnix --fail home modules`, and `bash -n` for changed shell scripts. Fix clear failures minimally and re-run the check.

Do not run `scripts/repo/git-sync.sh`, `activate.sh`, `nixos-rebuild`, or `sudo`. After checks pass, split changes into logical commits matching the repo's commit style, stage only the intended files, commit, and push. Never stage secrets. Report what was verified, what was committed, and whether the push succeeded.
