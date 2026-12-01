#!/usr/bin/env bash
# Commit every change (including Noctalia state) and push to GitHub.
#   ~/nixos-btw/scripts/git-sync.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

git add -A
if git diff --cached --quiet; then
  echo "Nothing to commit."
else
  git commit -m "Update $(date '+%F %H:%M')"
fi
git push
