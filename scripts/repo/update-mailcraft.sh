#!/usr/bin/env bash
# Update the pinned MailCraft .deb package to the latest stable GitHub release.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
FILE="${MAILCRAFT_FILE:-$REPO/pkgs/mailcraft/default.nix}"

command -v gh >/dev/null 2>&1 || {
  echo "MailCraft update skipped: gh not found."
  exit 0
}
[ -f "$FILE" ] || {
  echo "MailCraft update skipped: $FILE not found." >&2
  exit 1
}

latest="$(gh api repos/UCSLabs/mailcraft/releases/latest --jq '.tag_name' 2>/dev/null | sed 's/^v//')" || {
  echo "MailCraft update skipped: could not query GitHub."
  exit 0
}
if [[ ! "$latest" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "MailCraft update skipped: invalid upstream version '$latest'."
  exit 0
fi

current="$(sed -n 's/^  version = "\(.*\)";$/\1/p' "$FILE" | head -1)"
if [ "$latest" = "$current" ]; then
  echo "MailCraft is already $current."
  exit 0
fi

url="https://github.com/UCSLabs/mailcraft/releases/download/v${latest}/mailcraft-${latest}-linux-x86_64.deb"
echo "Updating MailCraft $current -> $latest ..."
hash="$(nix store prefetch-file --json "$url" | python3 -c 'import json,sys; print(json.load(sys.stdin)["hash"])')"
[ -n "$hash" ] || {
  echo "MailCraft update failed: no hash returned." >&2
  exit 1
}

sed -i "s|^  version = \".*\";|  version = \"$latest\";|" "$FILE"
sed -i "s|^    hash = \".*\";|    hash = \"$hash\";|" "$FILE"
echo "Updated $FILE; rebuild to apply."
