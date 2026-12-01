#!/usr/bin/env bash
# Re-install the OpenCode integrations used on this machine.
# Safe to run more than once.
set -euo pipefail

CFG="${XDG_CONFIG_HOME:-$HOME/.config}/opencode/opencode.json"

grep -q '"gitmcp"' "$CFG" 2>/dev/null ||
  opencode mcp add gitmcp --global --url https://gitmcp.io/docs

grep -q '"context7"' "$CFG" 2>/dev/null ||
  opencode mcp add context7 --global --url https://mcp.context7.com/mcp

grep -q 'ponytail' "$CFG" 2>/dev/null ||
  opencode plugin add @dietrichgebert/ponytail

echo "OpenCode integrations ready:"
opencode mcp list
opencode plugin list
