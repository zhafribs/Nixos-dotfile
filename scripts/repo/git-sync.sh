#!/usr/bin/env bash
# Commit every change (including Noctalia state) and push to GitHub.
#   ~/nixos-btw/scripts/repo/git-sync.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

git add -A
if ! command -v gitleaks >/dev/null 2>&1; then
  echo "error: gitleaks is required to check staged changes (rebuild first)" >&2
  exit 1
fi
if ! gitleaks protect --staged --no-banner; then
  echo "error: gitleaks found a potential secret in staged changes; aborting" >&2
  exit 1
fi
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
