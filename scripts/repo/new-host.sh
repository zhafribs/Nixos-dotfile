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

usage() {
  cat <<'EOF'
Usage: new-host.sh [--regenerate] [name [profile]]

Create or refresh hosts/<name> using hardware detected on this machine.
With no arguments, both name and profile default to the detected profile.

Options:
  -r, --regenerate  replace an existing hardware-configuration.nix
  -h, --help        show this help
EOF
}

regen=0
positional=()
while [ $# -gt 0 ]; do
  case "$1" in
    -r | --regenerate)
      regen=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    --)
      shift
      positional+=("$@")
      break
      ;;
    -*)
      echo "error: unknown option '$1' (try --help)" >&2
      exit 1
      ;;
    *)
      positional+=("$1")
      shift
      ;;
  esac
done
if [ "${#positional[@]}" -gt 2 ]; then
  echo "error: too many arguments (try --help)" >&2
  exit 1
fi
if [ "${#positional[@]}" -ge 1 ] && ! valid_hostname "${positional[0]}"; then
  echo "error: invalid host name '${positional[0]}' (letters, numbers or -; max 63)" >&2
  exit 1
fi
if [ "${#positional[@]}" -ge 2 ] && ! valid_hostname "${positional[1]}"; then
  echo "error: invalid profile name '${positional[1]}' (letters, numbers or -; max 63)" >&2
  exit 1
fi

detect_hardware

: "${MY_USERNAME:=$(id -un)}"
: "${MY_HOSTNAME:=$(hostname -s)}"

name="${positional[0]:-$DETECTED_PROFILE}"
profile="${positional[1]:-$DETECTED_PROFILE}"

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

if ! set_local_username "$REPO" "$MY_USERNAME"; then
  echo "error: invalid username '$MY_USERNAME' (letters, numbers, _ or -; max 32)" >&2
  exit 1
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
