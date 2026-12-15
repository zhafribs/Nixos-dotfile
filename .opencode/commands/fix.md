---
description: Diagnose and fix the last failed rebuild/update
agent: maintenance
---

Read `handoff.md` first. Diagnose the failed rebuild, update, pull, or push from the description or log path below. If none is provided, read `~/.cache/nixos-btw/last-failure.log` selectively with `grep`/`tail`; do not dump the whole log. Reproduce the failure, make the smallest complete fix, verify it, and update `handoff.md`.

Do not run `activate.sh`, `nixos-rebuild`, `sudo`, or `git push`; finish by telling the user to run `rebuild` themselves.

$ARGUMENTS
