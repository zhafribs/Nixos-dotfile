#!/usr/bin/env bash
# Add (or refresh) a machine in this flake.
#
#   bash scripts/repo/new-host.sh                          # name = detected profile
#   bash scripts/repo/new-host.sh intel-nvidia             # explicit name + profile
#   bash scripts/repo/new-host.sh my-laptop amd-amd-laptop
#   bash scripts/repo/new-host.sh --regenerate intel-nvidia
#
# Run this ON the target machine. It generates
# hosts/<name>/hardware-configuration.nix, writes the detected profile to
# hosts/<name>/profile.nix and a starter hosts/<name>/default.nix.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR/../.." && pwd)"
# shellcheck source=scripts/lib.sh
source "$REPO/scripts/lib.sh"

regen=0
if [ "${1:-}" = "--regenerate" ]; then
  regen=1
  shift
fi

detect_hardware

: "${MY_USERNAME:=$(id -un)}"
: "${MY_HOSTNAME:=$(hostname -s)}"

name="${1:-$DETECTED_PROFILE}"
profile="${2:-$DETECTED_PROFILE}"

if [ ! -f "$REPO/profiles/$profile.nix" ]; then
  echo "Unknown profile '$profile'. Available:" >&2
  find "$REPO/profiles" -maxdepth 1 -name '*.nix' -printf '  %f\n' |
    sed 's/\.nix$//' | sort >&2
  exit 1
fi

dir="$REPO/hosts/$name"
if [ -d "$dir" ] && [ "$regen" != 1 ]; then
  if host_matches_machine "$dir"; then
    rc=0
  else
    rc=$?
  fi
  if [ "$rc" = 1 ]; then
    echo "Host '$name' was generated for a different disk." >&2
    echo "Pick another name, or pass --regenerate to replace it with this machine's hardware." >&2
    exit 1
  fi
fi

if [ ! -d "$dir" ] || [ "$regen" = 1 ]; then
  generate_hardware_config "$dir" "$regen"
else
  echo "Host already exists: $dir (use --regenerate to refresh hardware)"
fi

write_profile_nix "$dir" "$profile"
write_host_default "$dir" "$name"
echo "$name" >"$REPO/current-host"

echo
echo "Created/updated: $dir"
echo "  profile: $profile"
echo "  hardware: $dir/hardware-configuration.nix"
echo
if [ -z "${NIXOS_ROOT:-}" ]; then
  # Fresh installs (NIXOS_ROOT set) continue into nixos-install instead;
  # activate.sh would rebuild the live ISO itself, not the target disk.
  echo "Apply it with:"
  echo "  bash $REPO/activate.sh $name"
fi
