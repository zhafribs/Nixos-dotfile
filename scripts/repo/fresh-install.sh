#!/usr/bin/env bash
# Interactive whole-disk fresh NixOS installer for the live ISO.
#
#   bash scripts/repo/fresh-install.sh <repo-dir> [--dry-run] [--minimal]
#
# The wizard selects a target disk and creates GPT partitions, formats them,
# mounts them, and runs nixos-install. Nothing is changed until ERASE is typed
# at the summary; --dry-run stops after the summary. --minimal installs only a
# bootable base system so the full config can be built after the first reboot.
set -euo pipefail

DRY_RUN=0
MINIMAL=0
REPO=""

usage() {
  cat <<'EOF'
Usage: fresh-install.sh <repo-dir> [--dry-run] [--minimal]

Interactive fresh NixOS install on a whole UEFI disk. Options: target disk,
root filesystem, EFI partition size, optional swap partition, username, full
name, optional Git email, and hostname. Type 'b' to go back, 'r' to restart
choices, or 'q' to cancel at any prompt. The disk is not modified until ERASE
is typed at the summary.

  --minimal   install only the bootable base (Limine, user, NetworkManager,
              git/curl); finish the full config after reboot with
              `bash ~/nixos-btw/activate.sh`
  --dry-run   show the plan and prompts without touching any disk
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --minimal) MINIMAL=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*)
      echo "error: unknown option '$1'" >&2
      usage >&2
      exit 2
      ;;
    *)
      [ -z "$REPO" ] || die "unexpected argument '$1'"
      REPO="$1"
      ;;
  esac
  shift
done
[ -n "$REPO" ] || {
  usage >&2
  exit 2
}
REPO="$(cd "$REPO" && pwd)"
[ -f "$REPO/flake.nix" ] || die "flake.nix not found in $REPO"
# shellcheck source=scripts/lib.sh
source "$REPO/scripts/lib.sh"

SELECTED_DISK=""
SELECTED_DISK_IDENTITY=""
SELECTED_DISK_SIZE_BYTES=""
ROOT_FS=""
ESP_MIB=""
SWAP_GIB=""
NEW_USER=""
NEW_FULL_NAME=""
NEW_GIT_EMAIL=""
NEW_HOST=""
SECURE_BOOT=0
BOOT_VERIFY_FAILED=0
ROOT_PART=""
ESP_PART=""
SWAP_PART=""
FRESH_MOUNTED_ROOT=0
FRESH_MOUNTED_BOOT=0
FRESH_SWAP_ACTIVE=0
FRESH_CLEANUP_DONE=0
PREFETCHED_TOOLS=""
CANDIDATE_DISKS=()

cleanup_fresh() {
  if [ "$FRESH_CLEANUP_DONE" = 1 ]; then
    return 0
  fi
  local failed=0
  if [ "$FRESH_MOUNTED_BOOT" = 1 ]; then
    if sudo umount /mnt/boot; then
      FRESH_MOUNTED_BOOT=0
    else
      failed=1
    fi
  fi
  if [ "$FRESH_MOUNTED_ROOT" = 1 ]; then
    if sudo umount /mnt; then
      FRESH_MOUNTED_ROOT=0
    else
      failed=1
    fi
  fi
  if [ "$FRESH_SWAP_ACTIVE" = 1 ]; then
    if [ -n "$SWAP_PART" ] && sudo swapoff "$SWAP_PART"; then
      FRESH_SWAP_ACTIVE=0
    else
      failed=1
    fi
  fi
  if [ "$failed" = 0 ]; then
    FRESH_CLEANUP_DONE=1
    return 0
  fi
  return 1
}

cleanup_fresh_on_exit() {
  local rc=$?
  trap - EXIT
  if ! cleanup_fresh; then
    echo "error: target cleanup was incomplete; check /mnt and swap before rebooting" >&2
  fi
  exit "$rc"
}
trap cleanup_fresh_on_exit EXIT

run_tool() {
  local pkg="$1" cmd="$2"
  shift 2
  if command -v "$cmd" >/dev/null 2>&1; then
    sudo "$cmd" "$@"
    return
  fi
  command -v nix-shell >/dev/null 2>&1 || die "missing '$cmd' and nix-shell is unavailable"
  local cmdq
  printf -v cmdq '%q ' "$cmd" "$@"
  echo "Using temporary Nix package '$pkg' for $cmd ..."
  nix-shell -p "$pkg" --run "sudo env PATH=\"\$PATH\" $cmdq"
}

prefetch_tool() {
  local pkg="$1" cmd="$2"
  if command -v "$cmd" >/dev/null 2>&1; then
    return 0
  fi
  case " $PREFETCHED_TOOLS " in
    *" $cmd "*) return 0 ;;
  esac
  command -v nix-shell >/dev/null 2>&1 || die "missing '$cmd' and nix-shell is unavailable (package '$pkg')"
  echo "Providing missing '$cmd' via nix-shell -p $pkg ..."
  if ! nix-shell -p "$pkg" --run "command -v $(printf '%q' "$cmd") >/dev/null"; then
    die "could not provide '$cmd' from package '$pkg'"
  fi
  PREFETCHED_TOOLS="$PREFETCHED_TOOLS $cmd"
}

secure_boot_enabled() {
  local file=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c
  [ -r "$file" ] && [ "$(od -An -tu1 -j4 -N1 "$file" 2>/dev/null | tr -d ' ')" = 1 ]
}

# In Setup Mode the firmware accepts new Secure Boot keys, so the install can
# sign Limine and enroll its own keys.
setup_mode_active() {
  local file=/sys/firmware/efi/efivars/SetupMode-8be4df61-93ca-11d2-aa0d-00e098032b8c
  [ -r "$file" ] && [ "$(od -An -tu1 -j4 -N1 "$file" 2>/dev/null | tr -d ' ')" = 1 ]
}

setup_mode_inactive() {
  local file=/sys/firmware/efi/efivars/SetupMode-8be4df61-93ca-11d2-aa0d-00e098032b8c
  [ -r "$file" ] && [ "$(od -An -tu1 -j4 -N1 "$file" 2>/dev/null | tr -d ' ')" = 0 ]
}

network_ok() {
  if command -v curl >/dev/null 2>&1; then
    curl -fsS --max-time 8 https://cache.nixos.org/nix-cache-info >/dev/null 2>&1
  elif command -v wget >/dev/null 2>&1; then
    wget -q --spider --timeout=8 https://cache.nixos.org/nix-cache-info >/dev/null 2>&1
  else
    return 1
  fi
}

ensure_network() {
  if network_ok; then
    echo "Network: ok"
    return 0
  fi
  echo "No internet connection detected."
  if command -v nmtui >/dev/null 2>&1; then
    local answer
    IFS= read -r -p "Open nmtui to connect now? [Y/n] " answer || exit 1
    case "${answer:-y}" in
      n | N | no | NO) ;;
      *) sudo nmtui || true ;;
    esac
  fi
  network_ok || die "internet is required for nixos-install and tool downloads; connect and rerun"
  echo "Network: ok"
}

disk_is_live_media() {
  local dev="$1"
  lsblk -nrpo FSTYPE,LABEL,MOUNTPOINTS "$dev" 2>/dev/null |
    grep -Eiq '(^|[[:space:]])(iso9660|squashfs)([[:space:]]|$)|/iso([^[:alnum:]]|$)|\.iso([^[:alnum:]]|$)|/run/initramfs([^[:alnum:]]|$)|/nix/(store|\.ro-store)|Ventoy'
}

disk_has_mounted_partitions() {
  local dev="$1"
  lsblk -nrpo MOUNTPOINTS "$dev" 2>/dev/null | grep -Eq '[^[:space:]]'
}

disk_identity() {
  local dev="$1" serial wwn
  serial=$(lsblk -dnpo SERIAL "$dev" | xargs)
  wwn=$(lsblk -dnpo WWN "$dev" | xargs)
  [ -n "$serial$wwn" ] || return 1
  printf 'serial=%s;wwn=%s\n' "$serial" "$wwn"
}

load_candidate_disks() {
  CANDIDATE_DISKS=()
  local dev
  while IFS= read -r dev; do
    [ -b "$dev" ] || continue
    if disk_is_live_media "$dev"; then
      continue
    fi
    CANDIDATE_DISKS+=("$dev")
  done < <(lsblk -dnpo NAME,TYPE | awk '$2 == "disk" { print $1 }')
  if [ "${#CANDIDATE_DISKS[@]}" -eq 0 ]; then
    echo "warning: no non-live disks detected; showing all disks." >&2
    while IFS= read -r dev; do
      [ -b "$dev" ] && CANDIDATE_DISKS+=("$dev")
    done < <(lsblk -dnpo NAME,TYPE | awk '$2 == "disk" { print $1 }')
  fi
  [ "${#CANDIDATE_DISKS[@]}" -gt 0 ] || die "no block disks found"
}

preflight() {
  [ "$(id -u)" -ne 0 ] || die "run this as your normal user, not root"
  [ -d /sys/firmware/efi ] || die "this installer needs the live ISO booted in UEFI mode"
  local cmd
  for cmd in sudo lsblk blkid findmnt flock mountpoint nixos-install nixos-generate-config nixos-enter awk tr od; do
    command -v "$cmd" >/dev/null 2>&1 || die "required command '$cmd' is missing"
  done
  if secure_boot_enabled && ! setup_mode_active; then
    die "Secure Boot is enforcing; unsigned Limine cannot boot. Disable it in the firmware, or put the firmware in Setup Mode to sign this install."
  fi
  if mountpoint -q /mnt; then
    die "/mnt is already a mountpoint; unmount it before running this installer"
  fi
  if mountpoint -q /mnt/boot; then
    die "/mnt/boot is already a mountpoint; unmount it before running this installer"
  fi
  ensure_network
  detect_hardware
}

read_answer() {
  local prompt="$1" var="$2" default="${3:-}" input
  if [ -n "$default" ]; then
    IFS= read -r -p "$prompt [$default]: " input || {
      echo
      exit 1
    }
  else
    IFS= read -r -p "$prompt: " input || {
      echo
      exit 1
    }
  fi
  case "$input" in
    b | B | back)
      echo
      return 1
      ;;
    r | R | restart)
      echo
      return 2
      ;;
    q | Q | quit)
      echo
      echo "Cancelled. Nothing was changed."
      exit 0
      ;;
  esac
  [ -n "$input" ] || input="$default"
  printf -v "$var" '%s' "$input"
  return 0
}

choose_disk() {
  load_candidate_disks
  echo
  echo "Available target disks:"
  local i dev size model serial tran
  for i in "${!CANDIDATE_DISKS[@]}"; do
    dev="${CANDIDATE_DISKS[$i]}"
    size=$(lsblk -dnpo SIZE "$dev" | xargs)
    model=$(lsblk -dnpo MODEL "$dev" | xargs)
    serial=$(lsblk -dnpo SERIAL "$dev" | xargs)
    tran=$(lsblk -dnpo TRAN "$dev" | xargs)
    printf '  %d) %s  %s  %s  %s  serial=%s' \
      "$((i + 1))" "$dev" "${size:-?}" "${model:-unknown}" "${tran:-?}" "${serial:-unknown}"
    if disk_has_mounted_partitions "$dev"; then
      printf '  [mounted partitions]'
    fi
    printf '\n'
  done
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Select disk number" answer
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! [[ "$answer" =~ ^[0-9]+$ ]]; then
      echo "Enter a number from 1 to ${#CANDIDATE_DISKS[@]}."
      continue
    fi
    answer=$((10#$answer))
    if [ "$answer" -lt 1 ] || [ "$answer" -gt "${#CANDIDATE_DISKS[@]}" ]; then
      echo "Enter a number from 1 to ${#CANDIDATE_DISKS[@]}."
      continue
    fi
    dev="${CANDIDATE_DISKS[$((answer - 1))]}"
    if disk_has_mounted_partitions "$dev"; then
      echo "$dev has mounted partitions; unmount them first and choose again."
      continue
    fi
    SELECTED_DISK="$dev"
    if ! SELECTED_DISK_IDENTITY=$(disk_identity "$dev"); then
      die "$dev has no serial or WWN; refusing to select a disk without a stable identity"
    fi
    SELECTED_DISK_SIZE_BYTES=$(lsblk -bdnpo SIZE "$dev" | tr -d '[:space:]')
    [[ "$SELECTED_DISK_SIZE_BYTES" =~ ^[0-9]+$ ]] || die "could not read the byte size of $dev"
    return 0
  done
}

choose_root_fs() {
  echo
  echo "Root filesystem:"
  echo "  1) ext4 (recommended)"
  echo "  2) btrfs (single volume)"
  echo "  3) xfs"
  echo "  4) f2fs"
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Filesystem [1-4]" answer 1
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    case "$answer" in
      1 | ext4) ROOT_FS=ext4; return 0 ;;
      2 | btrfs) ROOT_FS=btrfs; return 0 ;;
      3 | xfs) ROOT_FS=xfs; return 0 ;;
      4 | f2fs) ROOT_FS=f2fs; return 0 ;;
      *) echo "Choose 1, 2, 3, or 4." ;;
    esac
  done
}

choose_esp_mib() {
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "EFI system partition size in MiB" answer 1024
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! [[ "$answer" =~ ^[0-9]+$ ]]; then
      echo "Use a whole number from 256 to 4096 MiB."
      continue
    fi
    answer=$((10#$answer))
    if [ "$answer" -lt 256 ] || [ "$answer" -gt 4096 ]; then
      echo "Use a whole number from 256 to 4096 MiB."
      continue
    fi
    ESP_MIB="$answer"
    return 0
  done
}

disk_root_mib() {
  local disk_mib=$((SELECTED_DISK_SIZE_BYTES / 1024 / 1024))
  echo $((disk_mib - 1 - ESP_MIB - SWAP_GIB * 1024))
}

# Swap >= RAM enables hibernation, matching the wizard's own warning.
suggested_swap_gib() {
  local mem_kb
  mem_kb=$(awk '/^MemTotal:/ { print $2 }' /proc/meminfo)
  echo $(((mem_kb + 1024 * 1024 - 1) / 1024 / 1024))
}

choose_swap_gib() {
  local suggested
  suggested=$(suggested_swap_gib)
  echo "  (suggested ${suggested} GiB = RAM size, enables hibernation;"
  echo "   0 = no swap; b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Swap partition size in GiB" answer "$suggested"
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! [[ "$answer" =~ ^[0-9]+$ ]]; then
      echo "Use a whole number from 0 to 4096 GiB."
      continue
    fi
    answer=$((10#$answer))
    if [ "$answer" -gt 4096 ]; then
      echo "Use a whole number from 0 to 4096 GiB."
      continue
    fi
    SWAP_GIB="$answer"
    local root_mib
    root_mib=$(disk_root_mib)
    if [ "$root_mib" -lt $((20 * 1024)) ]; then
      echo "Root would be only $((root_mib / 1024)) GiB; choose a smaller swap/EFI partition so root is at least 20 GiB."
      continue
    fi
    return 0
  done
}

choose_username() {
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Username for the new system" answer nixos
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! valid_username "$answer"; then
      echo "Use letters, numbers, _ or -; max 32 characters; not a reserved system name."
      continue
    fi
    NEW_USER="$answer"
    return 0
  done
}

choose_full_name() {
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Full name for the new user" answer "NixOS User"
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! valid_full_name "$answer"; then
      echo "Use a non-empty name without quotes, backslashes, or dollar signs."
      continue
    fi
    NEW_FULL_NAME="$answer"
    return 0
  done
}

choose_git_email() {
  echo "  (optional; leave blank to skip setting Git user identity)"
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Git email for commits" answer
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! valid_git_email "$answer"; then
      echo "Use a simple single-address email, or leave blank."
      continue
    fi
    NEW_GIT_EMAIL="$answer"
    return 0
  done
}

choose_hostname() {
  local default_host="nixos-${DETECTED_PROFILE}"
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Hostname for the new system" answer "$default_host"
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    if ! valid_hostname "$answer"; then
      echo "Use letters, numbers or -; max 63 characters."
      continue
    fi
    NEW_HOST="$answer"
    return 0
  done
}

choose_secure_boot() {
  echo
  if ! setup_mode_active; then
    SECURE_BOOT=0
    echo "Secure Boot: off (firmware not in Setup Mode; see docs/install.md"
    echo "to sign a future install)."
    return 0
  fi
  echo "The firmware is in Setup Mode: this install can sign Limine and"
  echo "enroll its keys, so the system boots with Secure Boot enabled."
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer rc
    read_answer "Enable Secure Boot? [Y/n]" answer y
    rc=$?
    [ "$rc" -eq 0 ] || return "$rc"
    case "$answer" in
      y | Y | yes | YES) SECURE_BOOT=1; return 0 ;;
      n | N | no | NO) SECURE_BOOT=0; return 0 ;;
      *) echo "Answer y or n." ;;
    esac
  done
}

print_summary() {
  local size model serial
  size=$(lsblk -dnpo SIZE "$SELECTED_DISK" | xargs)
  model=$(lsblk -dnpo MODEL "$SELECTED_DISK" | xargs)
  serial=$(lsblk -dnpo SERIAL "$SELECTED_DISK" | xargs)
  echo
  echo "============================================================"
  echo " Fresh NixOS install summary"
  echo "============================================================"
  echo "Target disk:  $SELECTED_DISK  $size  ${model:-unknown}  serial=${serial:-unknown}"
  echo "Partition 1:  ${ESP_MIB} MiB EFI (FAT32) -> /mnt/boot"
  if [ "$SWAP_GIB" -gt 0 ]; then
    echo "Partition 2:  ${SWAP_GIB} GiB Linux swap"
    echo "Partition 3:  rest, ${ROOT_FS} -> /mnt"
  else
    echo "Partition 2:  rest, ${ROOT_FS} -> /mnt (no swap)"
  fi
  echo "Username:     $NEW_USER"
  echo "Full name:    $NEW_FULL_NAME"
  if [ -n "$NEW_GIT_EMAIL" ]; then
    echo "Git email:    $NEW_GIT_EMAIL"
  else
    echo "Git email:    (not set)"
  fi
  echo "Hostname:     $NEW_HOST"
  echo "Hardware:     $DETECTED_PROFILE"
  if [ "$MINIMAL" = 1 ]; then
    echo "Install mode: minimal stage 1 (finish with activate.sh after reboot)"
  fi
  if [ "$SECURE_BOOT" = 1 ]; then
    echo "Secure Boot:  signed Limine, keys enrolled during install"
  else
    echo "Secure Boot:  off"
  fi
  local mem_kb ram_gib
  mem_kb=$(awk '/^MemTotal:/ { print $2 }' /proc/meminfo)
  ram_gib=$(((mem_kb + 1024 * 1024 - 1) / 1024 / 1024))
  if [ "$SWAP_GIB" -gt 0 ] && [ "$SWAP_GIB" -lt "$ram_gib" ]; then
    echo "Note: swap ($SWAP_GIB GiB) is smaller than RAM (${ram_gib} GiB); hibernation may not work."
  elif [ "$SWAP_GIB" -eq 0 ]; then
    echo "Note: no swap partition; hibernation will be unavailable."
  fi
  echo
  echo "THIS WILL ERASE ALL DATA ON $SELECTED_DISK."
  echo "============================================================"
}

prefetch_plan_tools() {
  [ "$DRY_RUN" = 1 ] && return 0
  prefetch_tool parted parted
  prefetch_tool parted partprobe
  prefetch_tool dosfstools mkfs.fat
  prefetch_tool util-linux mkswap
  prefetch_tool util-linux swapon
  case "$ROOT_FS" in
    ext4) prefetch_tool e2fsprogs mkfs.ext4 ;;
    btrfs) prefetch_tool btrfs-progs mkfs.btrfs ;;
    xfs) prefetch_tool xfsprogs mkfs.xfs ;;
    f2fs) prefetch_tool f2fs-tools mkfs.f2fs ;;
  esac
}

confirm_summary() {
  print_summary
  prefetch_plan_tools
  echo "  (b=back, r=restart, q=quit)"
  while :; do
    local answer
    IFS= read -r -p "Type ERASE to proceed: " answer || {
      echo
      exit 1
    }
    case "$answer" in
      b | B | back) return 1 ;;
      r | R | restart) return 2 ;;
      q | Q | quit)
        echo "Cancelled. Nothing was changed."
        exit 0
        ;;
      ERASE)
        if [ "$DRY_RUN" = 1 ]; then
          echo "Dry run complete. No disk changes were made."
          exit 0
        fi
        return 0
        ;;
      *) echo "Type ERASE to confirm, or b/r/q." ;;
    esac
  done
}

partition_path() {
  local disk="$1" index="$2"
  case "$disk" in
    *[0-9]) printf '%sp%s\n' "$disk" "$index" ;;
    *) printf '%s%s\n' "$disk" "$index" ;;
  esac
}

revalidate_selected_disk() {
  local identity size
  if ! identity=$(disk_identity "$SELECTED_DISK"); then
    die "$SELECTED_DISK no longer has a readable serial/WWN identity; refusing to partition"
  fi
  size=$(lsblk -bdnpo SIZE "$SELECTED_DISK" | tr -d '[:space:]')
  if [ "$identity" != "$SELECTED_DISK_IDENTITY" ] || [ "$size" != "$SELECTED_DISK_SIZE_BYTES" ]; then
    die "selected disk changed since selection (identity or size mismatch); refusing to partition"
  fi
  if disk_has_mounted_partitions "$SELECTED_DISK"; then
    die "$SELECTED_DISK has mounted descendants; refusing to partition"
  fi
  if mountpoint -q /mnt || mountpoint -q /mnt/boot; then
    die "/mnt or /mnt/boot is already mounted; refusing to partition"
  fi
}

partition_and_format() {
  local esp_end=$((1 + ESP_MIB))
  local root_start="$esp_end"
  local root_index=2
  local swap_start swap_end

  ESP_PART=$(partition_path "$SELECTED_DISK" 1)
  if [ "$SWAP_GIB" -gt 0 ]; then
    SWAP_PART=$(partition_path "$SELECTED_DISK" 2)
    ROOT_PART=$(partition_path "$SELECTED_DISK" 3)
    root_index=3
  else
    SWAP_PART=""
    ROOT_PART=$(partition_path "$SELECTED_DISK" 2)
  fi

  echo
  echo "Partitioning $SELECTED_DISK (GPT) ..."
  # Serialize installers and keep the lock through installation.
  lock_dir="${XDG_RUNTIME_DIR:-$HOME/.cache}"
  mkdir -p -m700 "$lock_dir"
  exec 9>"$lock_dir/nixos-fresh-install.lock"
  flock -x -n 9 || die "another fresh installer is already running"
  revalidate_selected_disk
  run_tool parted parted --script "$SELECTED_DISK" mklabel gpt
  run_tool parted parted --script "$SELECTED_DISK" unit MiB mkpart NIXOS-ESP fat32 1 "$esp_end"
  run_tool parted parted --script "$SELECTED_DISK" set 1 esp on
  run_tool parted parted --script "$SELECTED_DISK" name 1 NIXOS-ESP
  if [ "$SWAP_GIB" -gt 0 ]; then
    swap_start="$esp_end"
    swap_end=$((swap_start + SWAP_GIB * 1024))
    run_tool parted parted --script "$SELECTED_DISK" unit MiB mkpart NIXOS-SWAP linux-swap "$swap_start" "$swap_end"
    run_tool parted parted --script "$SELECTED_DISK" name 2 NIXOS-SWAP
    root_start="$swap_end"
  fi
  run_tool parted parted --script "$SELECTED_DISK" unit MiB mkpart NIXOS-ROOT "$root_start" 100%
  run_tool parted parted --script "$SELECTED_DISK" name "$root_index" NIXOS-ROOT
  run_tool parted partprobe "$SELECTED_DISK"
  if command -v udevadm >/dev/null 2>&1; then
    sudo udevadm settle || true
  fi

  local _ ready
  for _ in {1..40}; do
    ready=1
    [ -b "$ESP_PART" ] || ready=0
    [ -b "$ROOT_PART" ] || ready=0
    if [ "$SWAP_GIB" -gt 0 ] && [ ! -b "$SWAP_PART" ]; then
      ready=0
    fi
    [ "$ready" = 1 ] && break
    sleep 0.25
  done
  [ "$ready" = 1 ] || die "new partitions did not appear under $SELECTED_DISK"

  echo "Formatting partitions ..."
  run_tool dosfstools mkfs.fat -F 32 -n NIXOS-ESP "$ESP_PART"
  if [ "$SWAP_GIB" -gt 0 ]; then
    run_tool util-linux mkswap -L NIXOS-SWAP "$SWAP_PART"
  fi
  case "$ROOT_FS" in
    ext4) run_tool e2fsprogs mkfs.ext4 -F -L NIXOS-ROOT "$ROOT_PART" ;;
    btrfs) run_tool btrfs-progs mkfs.btrfs -f -L NIXOS-ROOT "$ROOT_PART" ;;
    xfs) run_tool xfsprogs mkfs.xfs -f -L NIXOS-ROOT "$ROOT_PART" ;;
    f2fs) run_tool f2fs-tools mkfs.f2fs -f -l NIXOS-ROOT "$ROOT_PART" ;;
    *) die "unsupported root filesystem '$ROOT_FS'" ;;
  esac
}

mount_target() {
  if mountpoint -q /mnt; then
    die "/mnt is already a mountpoint"
  fi
  if mountpoint -q /mnt/boot; then
    die "/mnt/boot is already a mountpoint"
  fi
  sudo mkdir -p /mnt
  run_tool util-linux mount -t "$ROOT_FS" "$ROOT_PART" /mnt
  FRESH_MOUNTED_ROOT=1
  # Create /mnt/boot on the new root, not on the live ISO's /mnt.
  sudo mkdir -p /mnt/boot
  run_tool util-linux mount -t vfat "$ESP_PART" /mnt/boot
  FRESH_MOUNTED_BOOT=1
  if [ "$SWAP_GIB" -gt 0 ]; then
    run_tool util-linux swapon "$SWAP_PART"
    FRESH_SWAP_ACTIVE=1
  fi
}

# The live ISO's nix only knows cache.nixos.org; teach it the two Cachix
# caches (same lines as modules/system/nix.nix) so nixos-install downloads
# umbriel/noctalia/... instead of compiling them locally.
inject_live_nix_caches() {
  if sudo grep -q "zhafribs.cachix.org" /etc/nix/nix.conf 2>/dev/null; then
    return 0
  fi
  local caches
  caches="extra-substituters = https://noctalia.cachix.org https://zhafribs.cachix.org
extra-trusted-public-keys = noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4= zhafribs.cachix.org-1:+F+tSZIUyRiT0Voa/nRTTpDE357As8soTg5GEQ9alGY="
  if printf '\n# Added by fresh-install.sh for cached binary downloads\n%s\n' "$caches" |
    sudo tee -a /etc/nix/nix.conf >/dev/null 2>&1; then
    sudo systemctl restart nix-daemon 2>/dev/null || true
  else
    # ISOs that symlink /etc/nix/nix.conf into the read-only store cannot be
    # appended to; the caches then reach nixos-install through NIX_CONFIG.
    NIX_INSTALL_CONFIG="$caches"
    echo "note: /etc/nix/nix.conf is not writable; passing caches via NIX_CONFIG." >&2
  fi
}

print_boot_rescue() {
  cat >&2 <<EOF

Boot verification failed. NixOS is installed but may not boot.
From the live ISO, reinstall the bootloader before rebooting:

  sudo mkdir -p /mnt
  sudo mount "$ROOT_PART" /mnt
  sudo mkdir -p /mnt/boot
  sudo mount "$ESP_PART" /mnt/boot
  sudo nixos-enter --root /mnt
  NIXOS_INSTALL_BOOTLOADER=1 /nix/var/nix/profiles/system/bin/switch-to-configuration boot
  exit

If the firmware still ignores the new entry, pick the new disk ("UEFI OS")
in the firmware boot menu: the fallback \\EFI\\BOOT\\BOOTX64.EFI boots Limine
too, and this wizard installs it.
EOF
}

boot_verification_failed() {
  BOOT_VERIFY_FAILED=1
  print_boot_rescue
}

verify_secure_boot_install() {
  local limine="$1" fallback="$2" p sbctl="" sbctl_cmd
  local status_output verify_output signed_count
  for p in /mnt/nix/store/*-sbctl-*/bin/sbctl; do
    [ -x "$p" ] || continue
    sbctl="${p#/mnt}"
    break
  done
  if [ -z "$sbctl" ]; then
    echo "Secure Boot verification failed: sbctl is unavailable in the target system." >&2
    return 1
  fi

  # status checks generated target keys; SetupMode=0 proves enrollment finished.
  printf -v sbctl_cmd '%q --json status' "$sbctl"
  if ! status_output=$(sudo nixos-enter --root /mnt -c "$sbctl_cmd") ||
    ! grep -Eq '"installed"[[:space:]]*:[[:space:]]*true' <<<"$status_output" ||
    ! grep -Eq '"setup_mode"[[:space:]]*:[[:space:]]*false' <<<"$status_output" ||
    ! setup_mode_inactive; then
    echo "Secure Boot verification failed: target keys were not generated and enrolled." >&2
    return 1
  fi

  # nixos-enter does not guarantee lsblk is available inside the target, so
  # pin the ESP instead of letting sbctl auto-detect it through lsblk.
  printf -v sbctl_cmd 'ESP_PATH=/boot %q --json verify %q %q' "$sbctl" "${limine#/mnt}" "${fallback#/mnt}"
  if ! verify_output=$(sudo nixos-enter --root /mnt -c "$sbctl_cmd"); then
    echo "Secure Boot verification failed: sbctl could not verify Limine and its fallback." >&2
    return 1
  fi
  signed_count=$({ grep -oE '"is_signed"[[:space:]]*:[[:space:]]*1' <<<"$verify_output" || true; } | wc -l)
  if [ "$signed_count" -ne 2 ] ||
    grep -Eq '"is_signed"[[:space:]]*:[[:space:]]*(0|-1)' <<<"$verify_output"; then
    echo "Secure Boot verification failed: Limine or its fallback is not signed by the target keys." >&2
    return 1
  fi
}

# Some boards (this desktop's firmware among them) boot the fallback
# \\EFI\\BOOT\\BOOTX64.EFI instead of the Limine NVRAM entry; guarantee both.
verify_boot_install() {
  # A prefetch failure must produce rescue instructions, not abort the install.
  if ! (prefetch_tool efibootmgr efibootmgr); then
    boot_verification_failed
    return 0
  fi
  local limine="" p partuuid efi_output
  local fallback=/mnt/boot/EFI/BOOT/BOOTX64.EFI
  for p in /mnt/boot/EFI/limine/BOOTX64.EFI /mnt/boot/efi/limine/BOOTX64.EFI; do
    if [ -f "$p" ]; then
      limine="$p"
      break
    fi
  done
  if [ -z "$limine" ]; then
    boot_verification_failed
    return 0
  fi
  if ! sudo cmp -s "$limine" "$fallback"; then
    if [ -f "$fallback" ]; then
      local backup
      backup="$fallback.bak-$(date +%Y%m%d-%H%M%S)"
      if ! sudo cp -a "$fallback" "$backup"; then
        boot_verification_failed
        return 0
      fi
      echo "Backed up differing firmware fallback to $backup"
    fi
    if ! sudo mkdir -p /mnt/boot/EFI/BOOT || ! sudo cp "$limine" "$fallback"; then
      boot_verification_failed
      return 0
    fi
    echo "Installed Limine as the firmware fallback: $fallback"
  fi
  if ! sudo cmp -s "$limine" "$fallback"; then
    boot_verification_failed
    return 0
  fi

  if ! partuuid=$(lsblk -no PARTUUID "$ESP_PART" | head -1 | tr '[:upper:]' '[:lower:]'); then
    boot_verification_failed
    return 0
  fi
  if ! efi_output=$(run_tool efibootmgr efibootmgr -v 2>/dev/null); then
    boot_verification_failed
    return 0
  fi
  if [ -z "$partuuid" ] ||
    ! grep -i limine <<<"$efi_output" | grep -qi "gpt,$partuuid"; then
    boot_verification_failed
    return 0
  fi
  if [ "$SECURE_BOOT" = 1 ] && ! verify_secure_boot_install "$limine" "$fallback"; then
    boot_verification_failed
    return 0
  fi
  if [ "$SECURE_BOOT" = 1 ]; then
    echo "Boot verification ok: Limine and fallback match and are signed; target keys are enrolled; firmware entry points at the ESP."
  else
    echo "Boot verification ok: Limine and fallback match; firmware entry points at the ESP."
  fi
  run_tool efibootmgr efibootmgr | grep -E '^(BootOrder|BootCurrent)' || true
}

# Minimal stage-1 config: same hardware/boot/Secure Boot settings as the full
# host, but none of the desktop/gaming closure. flake.nix exposes it as
# nixosConfigurations.<host>-minimal while this generated file exists.
write_minimal_host() {
  local host="$1"
  local dir="$REPO/hosts/$host"
  mkdir -p "$dir"
  cat >"$dir/bootstrap.nix" <<EOF
# Generated by fresh-install.sh for the --minimal stage-1 install.
{...}: {
  imports = [
    ./hardware-configuration.nix
    ../../modules/bootstrap.nix
  ];

  networking.hostName = "$NEW_HOST";
  system.stateVersion = "26.11";

  my = {
    boot.secureBoot = $(nix_bool "$SECURE_BOOT");
  };
}
EOF
}

install_target() {
  detect_hardware
  local profile host install_attr
  profile="$DETECTED_PROFILE"
  host="$profile"
  if [ -d "$REPO/hosts/$host" ]; then
    host="$profile-$(date +%Y%m%d-%H%M%S)"
  fi

  if ! set_local_identity "$REPO" "$NEW_USER" "$NEW_FULL_NAME" "$NEW_GIT_EMAIL"; then
    die "could not save user identity to local.nix"
  fi

  NIXOS_ROOT=/mnt MY_USERNAME="$NEW_USER" MY_HOSTNAME="$NEW_HOST" MY_SECURE_BOOT="$SECURE_BOOT" \
    bash "$REPO/scripts/repo/new-host.sh" "$host" "$profile"

  install_attr="$host"
  if [ "$MINIMAL" = 1 ]; then
    write_minimal_host "$host"
    install_attr="$host-minimal"
    echo "Minimal stage-1: installing the bootable base only."
    echo "After reboot, finish with: bash ~/nixos-btw/activate.sh"
  fi

  inject_live_nix_caches

  echo
  echo "Installing NixOS to /mnt ..."
  # NIX_CONFIG carries the Cachix caches when /etc/nix/nix.conf is read-only.
  sudo env NIX_CONFIG="${NIX_INSTALL_CONFIG:-}" \
    nixos-install --flake "path:$REPO#$install_attr"

  if [ "$MINIMAL" = 1 ]; then
    # The target keeps the full host files for stage 2; the bootstrap attr is
    # only needed for this install and should not be copied into the repo.
    rm -f "$REPO/hosts/$host/bootstrap.nix"
  fi

  verify_boot_install

  echo
  echo "Set the login password for '$NEW_USER':"
  sudo nixos-enter --root /mnt -c "passwd '$NEW_USER'"

  sudo mkdir -p "/mnt/home/$NEW_USER"
  sudo cp -a "$REPO" "/mnt/home/$NEW_USER/nixos-btw"
  sudo nixos-enter --root /mnt \
    -c "chown -R '$NEW_USER:users' '/home/$NEW_USER/nixos-btw'"

  if secrets_dir=$(ventoy_dir); then
    local name
    for name in github_token tailscale_authkey opencode-auth.json opencode-go-usage; do
      [ -f "$secrets_dir/secrets/$name" ] || continue
      sudo install -Dm600 "$secrets_dir/secrets/$name" "/mnt/home/$NEW_USER/.config/secrets/$name"
    done
  fi
  if [ -d "/mnt/home/$NEW_USER/.config" ]; then
    sudo nixos-enter --root /mnt \
      -c "chown -R '$NEW_USER:users' '/home/$NEW_USER/.config'"
  fi

  if ! cleanup_fresh; then
    die "target cleanup failed; installation is not complete until /mnt and swap are detached"
  fi

  echo
  if [ "$BOOT_VERIFY_FAILED" = 1 ]; then
    echo "NixOS is installed, but the boot setup is incomplete."
    echo "Run the rescue steps printed above before rebooting."
  elif [ "$MINIMAL" = 1 ]; then
    echo "Minimal stage-1 NixOS is installed."
    echo "The full config will be built on the installed system after reboot."
  else
    echo "NixOS is installed."
  fi
  echo "1. Reboot and remove the USB."
  echo "2. Log in as '$NEW_USER'."
  echo "3. Run: bash ~/nixos-btw/activate.sh"
}

perform_install() {
  partition_and_format
  mount_target
  install_target
}

main() {
  preflight
  local step=1 rc
  while [ "$step" -le 10 ]; do
    set +e
    case "$step" in
      1) choose_disk; rc=$? ;;
      2) choose_root_fs; rc=$? ;;
      3) choose_esp_mib; rc=$? ;;
      4) choose_swap_gib; rc=$? ;;
      5) choose_username; rc=$? ;;
      6) choose_full_name; rc=$? ;;
      7) choose_git_email; rc=$? ;;
      8) choose_hostname; rc=$? ;;
      9) choose_secure_boot; rc=$? ;;
      10) confirm_summary; rc=$? ;;
    esac
    set -e
    case "$rc" in
      0) step=$((step + 1)) ;;
      1)
        if [ "$step" -gt 1 ]; then
          step=$((step - 1))
        fi
        ;;
      2)
        step=1
        SELECTED_DISK=""
        SELECTED_DISK_IDENTITY=""
        SELECTED_DISK_SIZE_BYTES=""
        ROOT_FS=""
        ESP_MIB=""
        SWAP_GIB=""
        NEW_USER=""
        NEW_FULL_NAME=""
        NEW_GIT_EMAIL=""
        NEW_HOST=""
        SECURE_BOOT=0
        ;;
      *) exit "$rc" ;;
    esac
  done
  perform_install
}

main "$@"
