#!/usr/bin/env bash
# Update the pinned PhoneBox PC agent to the latest stable GitHub release.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
FILE="${PHONEBOX_FILE:-$REPO/pkgs/phonebox-agent/default.nix}"

command -v gh >/dev/null 2>&1 || {
  echo "PhoneBox update skipped: gh not found."
  exit 0
}
[ -f "$FILE" ] || {
  echo "PhoneBox update skipped: $FILE not found." >&2
  exit 1
}

latest="$(gh api repos/ersinkoc/phonebox/releases/latest --jq '.tag_name' 2>/dev/null | sed 's/^v//')" || {
  echo "PhoneBox update skipped: could not query GitHub."
  exit 0
}
if [[ ! "$latest" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "PhoneBox update skipped: invalid upstream version '$latest'."
  exit 0
fi

current="$(sed -n 's/^  version = "\(.*\)";$/\1/p' "$FILE" | head -1)"
if [ "$latest" = "$current" ]; then
  echo "PhoneBox agent is already $current."
  exit 0
fi

url="https://github.com/ersinkoc/phonebox/releases/download/v${latest}/PhoneBoxAgent-${latest}-linux-x64.zip"
echo "Updating PhoneBox agent $current -> $latest ..."
hash="$(nix store prefetch-file --json "$url" | python3 -c 'import json,sys; print(json.load(sys.stdin)["hash"])')"
[ -n "$hash" ] || {
  echo "PhoneBox update failed: no hash returned." >&2
  exit 1
}

sed -i "s|^  version = \".*\";|  version = \"$latest\";|" "$FILE"
sed -i "s|^    hash = \".*\";|    hash = \"$hash\";|" "$FILE"
echo "Updated $FILE; rebuild to apply."
