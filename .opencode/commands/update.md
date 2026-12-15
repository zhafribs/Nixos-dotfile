---
description: Update pinned packages and flake inputs, fix build errors, do not switch
agent: maintenance
---

Run the non-switching part of the update flow in `~/nixos-btw`:

```bash
bash scripts/update-phonebox.sh
bash scripts/update-mailcraft.sh
nix flake update --flake ~/nixos-btw
```

Then evaluate and build the affected hosts, run `nix flake check --no-build`, and fix any failures with the smallest complete change. Do not run `direnv export`, `activate.sh`, `nixos-rebuild`, `sudo`, or `git push`. When checks pass, update `handoff.md` if the state changed and tell the user to run `update` or `rebuild` to switch.
