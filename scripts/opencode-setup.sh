#!/usr/bin/env bash
# Re-sync the OpenCode skill repositories.
#
# The OpenCode config, AGENTS.md, skills and MCP servers are managed by Home
# Manager in home/opencode.nix. This script only clones/updates the vendor
# repos that the declarative skill symlinks point at.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/.." && pwd)"

bash "$REPO/scripts/opencode-skills.sh" --vendor-only

echo "OpenCode config and skills are managed by Home Manager (home/opencode.nix)."
