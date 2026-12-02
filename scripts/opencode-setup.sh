#!/usr/bin/env bash
# Re-install the OpenCode integrations used on this machine.
# Safe to run more than once.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/.." && pwd)"
CFG="$HOME/.config/opencode/opencode.jsonc"

grep -q '"gitmcp"' "$CFG" 2>/dev/null ||
  opencode mcp add gitmcp --global --url https://gitmcp.io/docs

grep -q '"context7"' "$CFG" 2>/dev/null ||
  opencode mcp add context7 --global --url https://mcp.context7.com/mcp

bash "$REPO/scripts/opencode-skills.sh"

echo
echo "OpenCode integrations ready:"
opencode mcp list
opencode plugin list
