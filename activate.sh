#!/usr/bin/env bash
# Build and activate this flake on the current machine.
#
#   bash ~/nixos-btw/activate.sh
#       Detect this machine's CPU/GPU, then use (or create) the host named
#       after the matching profile, e.g. intel-nvidia or intel-nvidia-laptop.
#
#   bash ~/nixos-btw/activate.sh intel-nvidia
#       Force a profile (creates hosts/intel-nvidia if it does not exist).
#
#   bash ~/nixos-btw/activate.sh my-custom-host
#       Use an existing directory under hosts/.
#
# /etc/nixos is intentionally not used or modified: the flake in this folder
# is the single source of truth.
set -euo pipefail

SCRIPT_DIR="${BASH_SOURCE[0]%/*}"
[ "$SCRIPT_DIR" = "${BASH_SOURCE[0]}" ] && SCRIPT_DIR="."
REPO="$(cd "$SCRIPT_DIR" && pwd)"
HOSTS_DIR="$REPO/hosts"
PROFILES_DIR="$REPO/profiles"
# shellcheck source=scripts/lib.sh
source "$REPO/scripts/lib.sh"

usage() {
  cat <<'EOF'
Usage: activate.sh [options] [host-or-profile]

  (no argument)              detect this machine and use/create its profile host
  <profile>                  e.g. intel-nvidia, intel-nvidia-laptop, amd-amd
  <host>                     an existing directory under hosts/

Options:
  -d, --detect               show the detected hardware/profile and exit
  -l, --list                 list profiles and hosts, then exit
  -r, --regenerate           regenerate hardware-configuration.nix
  -f, --force                switch even if the host's disk UUIDs differ
      --host NAME            host directory to use/create
      --profile NAME         profile to write into the host
  -h, --help                 show this help

Examples:
  bash ~/nixos-btw/activate.sh
  bash ~/nixos-btw/activate.sh intel-nvidia-laptop
  bash ~/nixos-btw/activate.sh --host work-pc --profile amd-amd
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

validate_host_name() {
  valid_hostname "$1" || die "invalid host name '$1' (letters, numbers or -; max 63)"
}

validate_profile_name() {
  valid_hostname "$1" || die "invalid profile name '$1' (letters, numbers or -; max 63)"
}

validate_profile() {
  validate_profile_name "$1"
  [ -f "$PROFILES_DIR/$1.nix" ] || die "unknown profile '$1' (see --list)"
}

resolve_alias() {
  case "$1" in
    omen) echo intel-nvidia-laptop ;;
    msi-home) echo intel-nvidia ;;
    *) echo "$1" ;;
  esac
}

machine_suffix() {
  local id
  id=$(cat /etc/machine-id 2>/dev/null || true)
  [ -n "$id" ] || id=$(hostname 2>/dev/null || echo pc)
  printf '%s' "$id" | tr -cd '[:alnum:]' | cut -c1-8
}

list_profiles() {
  echo "Profiles:"
  local file name desc
  while IFS= read -r file; do
    name=$(basename "$file" .nix)
    desc=$(sed -n '1s/^# *//p' "$file")
    printf '  %-24s %s\n' "$name" "$desc"
  done < <(find "$PROFILES_DIR" -maxdepth 1 -name '*.nix' | sort)
}

list_hosts() {
  echo "Hosts:"
  local dir name prof marker rc
  for dir in "$HOSTS_DIR"/*/; do
    [ -d "$dir" ] || continue
    name=$(basename "$dir")
    prof=$(host_profile "$dir" 2>/dev/null || true)
    [ -n "$prof" ] || prof="(no profile)"
    if host_matches_machine "$dir"; then rc=0; else rc=$?; fi
    case "$rc" in
      0) marker="  <- this machine" ;;
      2) marker="  (disk check unavailable)" ;;
      *) marker="" ;;
    esac
    printf '  %-24s %s%s\n' "$name" "$prof" "$marker"
  done
  if [ -f "$REPO/current-host" ]; then
    echo
    printf 'Current host: %s\n' "$(cat "$REPO/current-host")"
  fi
}

show_detection() {
  echo "Detected hardware:"
  bash "$REPO/scripts/system/detect-hardware.sh" --human
  echo
  local candidate="$HOSTS_DIR/$DETECTED_PROFILE"
  if [ -d "$candidate" ]; then
    if host_matches_machine "$candidate"; then
      echo "Existing host '$DETECTED_PROFILE' matches this disk."
    else
      local rc=$?
      if [ "$rc" = 1 ]; then
        echo "Host '$DETECTED_PROFILE' exists but belongs to another disk; a suffixed host will be created."
      else
        echo "Host '$DETECTED_PROFILE' exists; disk match could not be verified."
      fi
    fi
  else
    echo "Host '$DETECTED_PROFILE' does not exist yet; it will be created."
  fi
}

# ------------------------------------------------------------ arguments ----
mode=activate
force=0
regenerate=0
host_override=""
profile_arg=""
positional=""

while [ $# -gt 0 ]; do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    -d | --detect)
      mode=detect
      shift
      ;;
    -l | --list)
      mode=list
      shift
      ;;
    -f | --force)
      force=1
      shift
      ;;
    -r | --regenerate)
      regenerate=1
      shift
      ;;
    --host)
      host_override="${2:-}"
      [ -n "$host_override" ] || die "--host needs a name"
      shift 2
      ;;
    --profile)
      profile_arg="${2:-}"
      [ -n "$profile_arg" ] || die "--profile needs a name"
      shift 2
      ;;
    --)
      shift
      positional="${1:-}"
      break
      ;;
    -*)
      die "unknown option '$1' (try --help)"
      ;;
    *)
      [ -z "$positional" ] || die "too many arguments"
      positional="$1"
      shift
      ;;
  esac
done

[ -z "$host_override" ] || validate_host_name "$host_override"
[ -z "$positional" ] || validate_host_name "$positional"
[ -z "$profile_arg" ] || validate_profile_name "$profile_arg"

detect_hardware

# Existing installs keep their current account and hostname. Fresh installs
# pass MY_USERNAME/MY_HOSTNAME from install.sh instead.
: "${MY_USERNAME:=$(id -un)}"
: "${MY_HOSTNAME:=$(hostname -s)}"

if [ "$DETECTED_GPU" = nvidia ] && [ "$DETECTED_NVIDIA_GENERATION" = auto ]; then
  echo "warning: unknown NVIDIA generation; assuming Turing or newer." >&2
  echo "         Override with NVIDIA_GENERATION=pascal (or kepler, maxwell, ...)." >&2
fi

case "$mode" in
  list)
    list_profiles
    echo
    list_hosts
    exit 0
    ;;
  detect)
    show_detection
    exit 0
    ;;
esac

# -------------------------------------------------------- pick the host ----
profile=""
host=""

if [ -n "$profile_arg" ]; then
  profile_arg=$(resolve_alias "$profile_arg")
  validate_profile "$profile_arg"
  profile="$profile_arg"
fi

if [ -n "$positional" ]; then
  positional=$(resolve_alias "$positional")
  if [ -d "$HOSTS_DIR/$positional" ]; then
    host="$positional"
    if [ -z "$profile" ]; then
      profile=$(host_profile "$HOSTS_DIR/$host" 2>/dev/null || true)
      [ -n "$profile" ] || die "host '$host' has no profile; use --profile <name>"
    fi
  elif [ -f "$PROFILES_DIR/$positional.nix" ]; then
    [ -n "$profile" ] || profile="$positional"
    host="${host_override:-$positional}"
  else
    die "unknown host or profile '$positional' (see --list)"
  fi
fi

if [ -n "$host_override" ] && [ -z "$host" ]; then
  host="$host_override"
  if [ -z "$profile" ] && [ -d "$HOSTS_DIR/$host" ]; then
    profile=$(host_profile "$HOSTS_DIR/$host" 2>/dev/null || true)
  fi
fi

# No explicit host: reuse current-host when it really belongs to this disk
# (this preserves custom host names), otherwise fall back to auto-detection.
if [ -z "$host" ] && [ -z "$profile" ] && [ -f "$REPO/current-host" ]; then
  current=$(cat "$REPO/current-host" 2>/dev/null || true)
  [ -z "$current" ] || validate_host_name "$current"
  if [ -n "$current" ] && [ -d "$HOSTS_DIR/$current" ] &&
    host_matches_machine "$HOSTS_DIR/$current"; then
    host="$current"
    profile=$(host_profile "$HOSTS_DIR/$host" 2>/dev/null || true)
  fi
fi

if [ -z "$host" ]; then
  # Auto mode: name the host after the detected profile.
  [ -n "$profile" ] || profile="$DETECTED_PROFILE"
  validate_profile "$profile"
  host="$profile"

  if [ -d "$HOSTS_DIR/$host" ]; then
    if host_matches_machine "$HOSTS_DIR/$host"; then
      : # same machine
    else
      rc=$?
      if [ "$rc" = 1 ]; then
        # Same profile, different machine (e.g. two identical laptops).
        base="$profile-$(machine_suffix)"
        host="$base"
        if [ -d "$HOSTS_DIR/$host" ] && ! host_matches_machine "$HOSTS_DIR/$host"; then
          host="$base-$RANDOM"
        fi
        echo "Profile host '$profile' belongs to another disk; using '$host'."
      else
        echo "warning: could not verify that '$host' belongs to this disk." >&2
      fi
    fi
  fi
fi

[ -n "$profile" ] || die "could not determine a profile; pass one explicitly (see --list)"
validate_profile "$profile"

host_dir="$HOSTS_DIR/$host"

# --------------------------------------------------- create / update host ----
if [ -d "$host_dir" ]; then
  if host_matches_machine "$host_dir"; then
    : # ok
  else
    rc=$?
    if [ "$rc" = 1 ] && [ "$force" != 1 ]; then
      die "host '$host' was generated for a different disk (UUID mismatch).
Use --force to switch anyway, or --host <new-name> to create a separate host."
    fi
    [ "$rc" = 2 ] && echo "warning: could not verify the disk UUIDs of host '$host'." >&2
  fi

  if [ "$regenerate" = 1 ]; then
    generate_hardware_config "$host_dir" 1
  fi
else
  if ! set_local_username "$REPO" "$MY_USERNAME"; then
    die "invalid username '$MY_USERNAME' (letters, numbers, _ or -; max 32)"
  fi
  generate_hardware_config "$host_dir" 0
  write_host_default "$host_dir" "$host"
fi

# profile.nix is always regenerated so bus IDs / GPU generation stay current.
write_profile_nix "$host_dir" "$profile"

echo "$host" >"$REPO/current-host"

# Format generated host files so the first commit matches CI (best effort).
if ! format_generated_host "$REPO" "$host_dir" >/dev/null 2>&1; then
  echo "warning: could not format generated host files; run: nix fmt" >&2
fi

# A previous layout may have linked ~/.config/<app> straight to the repo.
# Home Manager writes *through* such a link, which put store links inside the
# repo and made niri's config loop. Clear them first; Home Manager recreates
# everything it manages below.
clean_stale_config_links

# Restore the portable tokens from the Ventoy stick when they are missing.
restore_secrets
if [ -f "$HOME/.config/secrets/tailscale_authkey" ] &&
  systemctl cat tailscaled-autoconnect.service >/dev/null 2>&1 &&
  ! systemctl is-active --quiet tailscaled-autoconnect.service; then
  sudo systemctl start tailscaled-autoconnect.service || true
fi

echo
echo "Activating host '$host' (profile: $profile) ..."

# NIX_CONFIG makes --flake work even before flakes are enabled in the system.
# "path:" makes Nix include freshly generated, not-yet-committed host files
# (a plain path inside a git repo would only see tracked files).
rebuild_log=$(mktemp)
trap 'rm -f "$rebuild_log"' EXIT

if sudo env NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-rebuild switch --flake "path:$REPO#$host" 2>&1 | tee "$rebuild_log"; then
  :
elif grep -q "switchInhibitors" "$rebuild_log"; then
  # A critical component (currently the D-Bus implementation) cannot be
  # hot-swapped. Install the new generation for the next boot instead.
  echo
  echo "Critical system services changed; installing for the next boot instead ..."
  sudo env NIX_CONFIG="experimental-features = nix-command flakes" \
    nixos-rebuild boot --flake "path:$REPO#$host"
  echo
  echo "Reboot to apply the new generation: sudo reboot"
  exit 0
else
  exit 1
fi

rm -f "$rebuild_log"
trap - EXIT

# nixos-rebuild only restarts Home Manager when its generation changes, so a
# link removed by clean_stale_config_links (or anything else) would stay gone
# on a no-op switch. Re-run its activation to restore the managed links.
if ! sudo systemctl restart "home-manager-${USER:-$(id -un)}.service" 2>/dev/null; then
  echo "warning: could not restart Home Manager; ~/.config links may be stale" >&2
fi

# If a stale link ever slipped through, the repo now holds store links instead
# of the real config files. Warn immediately rather than after niri breaks.
if find "$REPO/home" -type l -lname '/nix/store/*' -print -quit | grep -q .; then
  echo "warning: this repo now contains store symlinks (its files were clobbered)." >&2
  echo "         restore them, e.g. git -C '$REPO' checkout -- home/" >&2
fi

# Keep the user's OpenCode skill collection in sync with this repo.
if [ "${EUID:-$(id -u)}" -eq 0 ]; then
  echo "warning: run activate.sh as your user, not root; skipping OpenCode skills." >&2
elif command -v opencode >/dev/null 2>&1; then
  bash "$REPO/scripts/repo/opencode-skills.sh" --vendor-only || \
    echo "warning: could not sync OpenCode skill repos." >&2
fi

# PhoneBox keeps per-machine state; apply the shared Page 4 shortcuts and icons.
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  python3 "$REPO/scripts/system/phonebox-sync" || \
    echo "warning: could not sync PhoneBox shortcuts." >&2
fi

echo
echo "Activated host '$host'."
echo "Reboot if the kernel or GPU driver changed:"
echo "    sudo reboot"
