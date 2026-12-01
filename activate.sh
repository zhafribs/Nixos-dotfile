#!/usr/bin/env bash
# Build and activate this flake on the current machine.
#
#   bash ~/nixos-btw/activate.sh            # host from ./current-host
#   bash ~/nixos-btw/activate.sh otherpc    # explicit host
#
# /etc/nixos is intentionally not used or modified: the flake in this folder
# is the single source of truth.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOST="${1:-$(cat "$REPO/current-host" 2>/dev/null || echo omen)}"

if [ ! -d "$REPO/hosts/$HOST" ]; then
  echo "Unknown host '$HOST'. Available hosts:" >&2
  find "$REPO/hosts" -mindepth 1 -maxdepth 1 -type d -printf '  %f\n' >&2
  exit 1
fi

echo "$HOST" > "$REPO/current-host"

# NIX_CONFIG makes --flake work even before flakes are enabled in the system.
sudo env NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-rebuild switch --flake "$REPO#$HOST"

echo
echo "Activated host '$HOST'."
echo "Reboot if the kernel or GPU driver changed:"
echo "    sudo reboot"
