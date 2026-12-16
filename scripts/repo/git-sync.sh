#!/usr/bin/env bash
# Commit every change (including Noctalia state) and push to GitHub.
#   ~/nixos-btw/scripts/repo/git-sync.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

git add -A
if git diff --cached --quiet; then
  echo "Nothing to commit."
else
  git commit -m "Update $(date '+%F %H:%M')"
fi

branch="$(git rev-parse --abbrev-ref HEAD)"
if git rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
  git push
else
  git push --set-upstream origin "$branch"
fi
