---
description: Pre-push checks and verification; does not commit or push
agent: maintenance
---

In `~/nixos-btw`, inspect `git status --short` and `git diff --stat` (use `git diff` as needed). Run `nix fmt`.

If Nix, module, home, or script files changed, run the relevant non-switching verification: `nix eval` and `nix build --no-link` for the affected hosts (both for shared changes), `nix flake check --no-build`, `statix check .`, `deadnix --fail home modules`, and `bash -n` for changed shell scripts. Fix clear failures minimally and re-run the check.

Do not run `git add`, `git commit`, `git push`, `scripts/repo/git-sync.sh`, `activate.sh`, `nixos-rebuild`, or `sudo`. Sum up what was verified and what was not, then tell the user to run `push` themselves.
