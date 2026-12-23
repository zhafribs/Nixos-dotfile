#!/usr/bin/env bash
# Mock globals are consumed by the sourced installer.
# shellcheck disable=SC2034
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
INSTALLER="$ROOT/scripts/repo/fresh-install.sh"
failures=0

fail() {
  echo "not ok: $*" >&2
  exit 1
}

assert_eq() {
  [ "$1" = "$2" ] || fail "expected '$1', got '$2'"
}

load_installer() {
  # Source functions without running the wizard or its EXIT trap.
  # shellcheck source=/dev/null
  source <(sed '$d' "$INSTALLER") "$ROOT"
  trap - EXIT
}

test_decimal_answers() (
  load_installer
  read_answer() { printf -v "$2" '%s' "$TEST_ANSWER"; }
  suggested_swap_gib() { echo 8; }

  TEST_ANSWER=0512
  choose_esp_mib
  assert_eq 512 "$ESP_MIB"

  SELECTED_DISK_SIZE_BYTES=$((100 * 1024 * 1024 * 1024))
  TEST_ANSWER=010
  choose_swap_gib
  assert_eq 10 "$SWAP_GIB"

  load_candidate_disks() { CANDIDATE_DISKS=(/dev/test-disk); }
  disk_has_mounted_partitions() { return 1; }
  disk_identity() { echo 'serial=stable;wwn=stable'; }
  lsblk() {
    case "$*" in
      *"-bdnpo SIZE"*) echo 107374182400 ;;
      *SIZE*) echo 100G ;;
      *MODEL*) echo Test ;;
      *SERIAL*) echo stable ;;
    esac
  }
  TEST_ANSWER=01
  choose_disk >/dev/null
  assert_eq /dev/test-disk "$SELECTED_DISK"
  assert_eq 'serial=stable;wwn=stable' "$SELECTED_DISK_IDENTITY"
)

test_cleanup_success_is_idempotent() (
  load_installer
  calls=0
  sudo() { calls=$((calls + 1)); }
  FRESH_MOUNTED_ROOT=1
  FRESH_MOUNTED_BOOT=1
  FRESH_SWAP_ACTIVE=1
  SWAP_PART=/dev/test-swap
  cleanup_fresh
  assert_eq 0 "$FRESH_MOUNTED_ROOT"
  assert_eq 0 "$FRESH_MOUNTED_BOOT"
  assert_eq 0 "$FRESH_SWAP_ACTIVE"
  assert_eq 3 "$calls"
  cleanup_fresh
  assert_eq 3 "$calls"
)

test_cleanup_failure_keeps_flags() (
  load_installer
  sudo() {
    if [ "${1:-}" = umount ] && [ "${2:-}" = /mnt/boot ]; then return 1; fi
    if [ "${1:-}" = swapoff ]; then return 1; fi
    return 0
  }
  FRESH_MOUNTED_ROOT=1
  FRESH_MOUNTED_BOOT=1
  FRESH_SWAP_ACTIVE=1
  SWAP_PART=/dev/test-swap
  if cleanup_fresh; then fail "failed cleanup returned success"; fi
  assert_eq 1 "$FRESH_MOUNTED_BOOT"
  assert_eq 0 "$FRESH_MOUNTED_ROOT"
  assert_eq 1 "$FRESH_SWAP_ACTIVE"
  assert_eq 0 "$FRESH_CLEANUP_DONE"
)

test_exit_status_is_preserved() (
  load_installer
  declare -F cleanup_fresh_on_exit >/dev/null || return 1
  sudo() { return 0; }
  set +e
  (
    FRESH_MOUNTED_ROOT=1
    FRESH_MOUNTED_BOOT=1
    FRESH_SWAP_ACTIVE=1
    SWAP_PART=/dev/test-swap
    trap cleanup_fresh_on_exit EXIT
    exit 42
  )
  rc=$?
  set -e
  assert_eq 42 "$rc"

  set +e
  (
    sudo() { return 1; }
    FRESH_MOUNTED_ROOT=1
    FRESH_MOUNTED_BOOT=1
    FRESH_SWAP_ACTIVE=1
    SWAP_PART=/dev/test-swap
    trap cleanup_fresh_on_exit EXIT
    exit 43
  ) >/dev/null 2>&1
  rc=$?
  set -e
  assert_eq 43 "$rc"
)

test_final_disk_guard() (
  load_installer
  SELECTED_DISK=/dev/test-disk
  SELECTED_DISK_IDENTITY='serial=stable;wwn=stable'
  SELECTED_DISK_SIZE_BYTES=1000
  CURRENT_IDENTITY=$SELECTED_DISK_IDENTITY
  CURRENT_SIZE=$SELECTED_DISK_SIZE_BYTES
  MOUNTED=0
  MNT_BUSY=0
  disk_identity() { echo "$CURRENT_IDENTITY"; }
  lsblk() { echo "$CURRENT_SIZE"; }
  disk_has_mounted_partitions() { [ "$MOUNTED" = 1 ]; }
  mountpoint() { [ "$MNT_BUSY" = 1 ]; }

  revalidate_selected_disk || return 1
  if (CURRENT_IDENTITY='serial=other;wwn=other'; revalidate_selected_disk >/dev/null 2>&1); then
    fail "disk identity mismatch passed"
  fi
  if (CURRENT_SIZE=1001; revalidate_selected_disk >/dev/null 2>&1); then
    fail "disk size mismatch passed"
  fi
  if (MOUNTED=1; revalidate_selected_disk >/dev/null 2>&1); then
    fail "mounted descendant passed"
  fi
  if (MNT_BUSY=1; revalidate_selected_disk >/dev/null 2>&1); then
    fail "busy target mount passed"
  fi
)

test_partition_lock_order() (
  grep -q 'flock -x -n 9' "$INSTALLER" || fail "exclusive nonblocking flock missing"
  awk '
    /^[[:space:]]+revalidate_selected_disk$/ {
      getline
      if ($0 !~ /run_tool parted parted --script "\$SELECTED_DISK" mklabel gpt/) exit 1
      found=1
    }
    END { if (!found) exit 1 }
  ' "$INSTALLER" || fail "mklabel is not immediately protected by final revalidation"
)

load_installer_at() {
  local target="$1"
  # shellcheck source=/dev/null
  source <(sed -e '$d' -e "s|/mnt|$target|g" "$INSTALLER") "$ROOT"
  trap - EXIT
}

test_secure_boot_verification() (
  local target limine fallback
  target=$(mktemp -d "${TMPDIR:-/tmp}/fresh-secure.XXXXXX")
  mkdir -p "$target/nix/store/mock-sbctl-0/bin" "$target/boot/EFI/limine" "$target/boot/EFI/BOOT"
  touch "$target/nix/store/mock-sbctl-0/bin/sbctl"
  chmod +x "$target/nix/store/mock-sbctl-0/bin/sbctl"
  limine="$target/boot/EFI/limine/BOOTX64.EFI"
  fallback="$target/boot/EFI/BOOT/BOOTX64.EFI"
  printf 'limine\n' >"$limine"
  cp "$limine" "$fallback"

  load_installer_at "$target"
  trap 'rm -rf "$target"' EXIT
  setup_mode_inactive() { return 0; }
  : >"$target/sbctl-calls"
  sudo() {
    printf '%s\n' "$*" >>"$target/sbctl-calls"
    case "$*" in
      *'--json status'*) printf '%s\n' "$SBCTL_STATUS" ;;
      *'--json verify'*) printf '%s\n' "$SBCTL_VERIFY" ;;
      *) return 1 ;;
    esac
  }

  SBCTL_STATUS='{"installed":true,"setup_mode":false}'
  SBCTL_VERIFY='[{"is_signed":1},{"is_signed":1}]'
  verify_secure_boot_install "$limine" "$fallback"
  grep -Eq 'ESP_PATH=/boot.*--json verify' "$target/sbctl-calls" ||
    fail "sbctl verify did not pin the target ESP"

  SBCTL_VERIFY='[{"is_signed":1},{"is_signed":0}]'
  if verify_secure_boot_install "$limine" "$fallback" >/dev/null 2>&1; then
    fail "unsigned fallback passed Secure Boot verification"
  fi

  SBCTL_VERIFY='null'
  if verify_secure_boot_install "$limine" "$fallback" >/dev/null 2>&1; then
    fail "malformed sbctl output passed Secure Boot verification"
  fi

  SBCTL_VERIFY='[{"is_signed":1},{"is_signed":1}]'
  SBCTL_STATUS='{"installed":true,"setup_mode":true}'
  if verify_secure_boot_install "$limine" "$fallback" >/dev/null 2>&1; then
    fail "incomplete key enrollment passed Secure Boot verification"
  fi
)

test_boot_fallback_backup_and_copy_failure() (
  local target limine fallback
  target=$(mktemp -d "${TMPDIR:-/tmp}/fresh-boot.XXXXXX")
  mkdir -p "$target/boot/EFI/limine" "$target/boot/EFI/BOOT"
  limine="$target/boot/EFI/limine/BOOTX64.EFI"
  fallback="$target/boot/EFI/BOOT/BOOTX64.EFI"
  printf 'new limine\n' >"$limine"
  printf 'old fallback\n' >"$fallback"
  MOCK_PARTUUID='aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'

  load_installer_at "$target"
  trap 'rm -rf "$target"' EXIT
  SECURE_BOOT=0
  ESP_PART=/dev/test-esp
  BOOT_VERIFY_FAILED=0
  prefetch_tool() { return 0; }
  lsblk() { printf '%s\n' "$MOCK_PARTUUID"; }
  run_tool() { printf 'Boot0001* Limine HD(1,GPT,%s)/File(\\EFI\\limine\\BOOTX64.EFI)\n' "$MOCK_PARTUUID"; }
  sudo() {
    if [ "${FAIL_REPLACEMENT:-0}" = 1 ] && [ "$1" = cp ] && [ "$2" != -a ]; then
      return 1
    fi
    command "$@"
  }

  verify_boot_install >/dev/null
  assert_eq "$(cat "$limine")" "$(cat "$fallback")"
  local backups=("$target"/boot/EFI/BOOT/BOOTX64.EFI.bak-*)
  [ -f "${backups[0]}" ] || fail "differing fallback was not backed up"

  printf 'different new limine\n' >"$limine"
  printf 'old fallback\n' >"$fallback"
  FAIL_REPLACEMENT=1
  BOOT_VERIFY_FAILED=0
  verify_boot_install >/dev/null 2>&1
  assert_eq 1 "$BOOT_VERIFY_FAILED"
  assert_eq 'old fallback' "$(cat "$fallback")"
)

test_generated_host_uses_local_defaults() (
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/fresh-host.XXXXXX")"
  trap 'rm -rf "$dir"' EXIT
  # shellcheck source=scripts/lib.sh
  source "$ROOT/scripts/lib.sh"
  DETECTED_CPU=intel DETECTED_GPU=amd DETECTED_FORM_FACTOR=desktop \
    DETECTED_PROFILE=intel-amd write_host_default "$dir" test-host
  ! grep -qE '^[[:space:]]*(userDescription|timeZone|username) =' "$dir/default.nix" ||
    fail "generated host overrides local.nix defaults"
)

test_set_local_username() (
  local repo
  repo="$(mktemp -d "${TMPDIR:-/tmp}/fresh-local.XXXXXX")"
  trap 'rm -rf "$repo"' EXIT
  # shellcheck source=scripts/lib.sh
  source "$ROOT/scripts/lib.sh"
  printf '{\n  username = "zhafrisbs";\n  fullName = "Someone";\n}\n' >"$repo/local.nix"
  set_local_username "$repo" alice || fail "set_local_username failed"
  grep -Fq 'username = "alice";' "$repo/local.nix" || fail "local.nix username was not updated"
  grep -Fq 'fullName = "Someone";' "$repo/local.nix" || fail "local.nix lost other fields"
  if set_local_username "$repo" root; then fail "set_local_username accepted reserved root"; fi
)

test_set_local_identity() (
  local repo
  repo="$(mktemp -d "${TMPDIR:-/tmp}/fresh-identity.XXXXXX")"
  trap 'rm -rf "$repo"' EXIT
  # shellcheck source=scripts/lib.sh
  source "$ROOT/scripts/lib.sh"
  cat >"$repo/local.nix" <<'EOF'
{
  username = "zhafrisbs";
  fullName = "Old Name";
  timeZone = "Asia/Kuala_Lumpur";
  keyboardLayout = "us";

  gitUserName = "Old Name";
  gitEmail = "old@example.com";
}
EOF
  set_local_identity "$repo" alice "Alice Smith" "alice@example.com" ||
    fail "set_local_identity failed"
  grep -Fq 'username = "alice";' "$repo/local.nix" || fail "identity username not written"
  grep -Fq 'fullName = "Alice Smith";' "$repo/local.nix" || fail "identity fullName not written"
  grep -Fq 'gitUserName = "Alice Smith";' "$repo/local.nix" || fail "identity gitUserName not written"
  grep -Fq 'gitEmail = "alice@example.com";' "$repo/local.nix" || fail "identity gitEmail not written"
  grep -Fq 'timeZone = "Asia/Kuala_Lumpur";' "$repo/local.nix" || fail "identity lost timeZone"

  set_local_identity "$repo" alice "Alice Smith" "" || fail "empty Git email was rejected"
  grep -Fq 'gitEmail = "";' "$repo/local.nix" || fail "empty Git email was not written"

  if set_local_identity "$repo" alice 'Bad "Name"' "a@b.c"; then
    fail "identity accepted a quoted full name"
  fi
  if set_local_identity "$repo" alice "Alice Smith" "not-an-email"; then
    fail "identity accepted an invalid email"
  fi
)

test_generated_hardware_hardens_boot() (
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/fresh-hw.XXXXXX")"
  trap 'rm -rf "$dir"' EXIT
  # shellcheck source=scripts/lib.sh
  source "$ROOT/scripts/lib.sh"
  sudo() {
    cat <<'EOF'
{ config, lib, pkgs, modulesPath, ... }:
{
  fileSystems."/boot" =
    { device = "/dev/disk/by-uuid/AAAA-BBBB";
      fsType = "vfat";
      options = [ "fmask=0022" "dmask=0022" ];
    };
}
EOF
  }
  generate_hardware_config "$dir" 0 >/dev/null
  grep -Fq 'fmask=0077' "$dir/hardware-configuration.nix" || fail "generated ESP was not hardened (fmask)"
  grep -Fq 'dmask=0077' "$dir/hardware-configuration.nix" || fail "generated ESP was not hardened (dmask)"
  ! grep -Fq '0022' "$dir/hardware-configuration.nix" || fail "generated ESP kept 0022"
)

test_format_generated_host_targets_host_files() (
  local repo dir
  repo="$(mktemp -d "${TMPDIR:-/tmp}/fresh-format.XXXXXX")"
  trap 'rm -rf "$repo"' EXIT
  dir="$repo/hosts/test-host"
  mkdir -p "$dir"
  touch "$dir/hardware-configuration.nix" "$dir/profile.nix" "$dir/default.nix"
  # shellcheck source=scripts/lib.sh
  source "$ROOT/scripts/lib.sh"
  nix() {
    printf '%s\n' "$*" >"$repo/nix-args"
  }
  format_generated_host "$repo" "$dir" || fail "format_generated_host failed"
  grep -Fq "fmt -- $dir/hardware-configuration.nix $dir/profile.nix $dir/default.nix" \
    "$repo/nix-args" || fail "formatter was not given only the generated host files"
)

test_identity_prompts() (
  load_installer
  read_answer() {
    printf -v "$2" '%s' "$TEST_ANSWER"
    return 0
  }
  TEST_ANSWER="Alice Smith"
  choose_full_name
  assert_eq "Alice Smith" "$NEW_FULL_NAME"
  TEST_ANSWER=""
  choose_git_email
  assert_eq "" "$NEW_GIT_EMAIL"
  TEST_ANSWER="alice@example.com"
  choose_git_email
  assert_eq "alice@example.com" "$NEW_GIT_EMAIL"
)

test_default_username_is_valid() (
  # shellcheck source=scripts/lib.sh
  source "$ROOT/scripts/lib.sh"
  valid_username nixos || fail "fresh-install default username 'nixos' is rejected"
  if valid_username root; then fail "reserved username 'root' was accepted"; fi
)

test_minimal_bootstrap_host() (
  local repo f
  repo=$(mktemp -d "${TMPDIR:-/tmp}/fresh-minimal.XXXXXX")
  trap 'rm -rf "$repo"' EXIT
  load_installer
  REPO="$repo"
  NEW_USER=alice NEW_HOST=stage1-box SECURE_BOOT=1
  write_minimal_host intel-nvidia-test
  f="$repo/hosts/intel-nvidia-test/bootstrap.nix"
  [ -f "$f" ] || fail "minimal bootstrap.nix was not written"
  grep -Fq '    ./hardware-configuration.nix' "$f" || fail "bootstrap.nix lost hardware config import"
  grep -Fq '    ../../modules/bootstrap.nix' "$f" || fail "bootstrap.nix lost bootstrap module import"
  grep -Fq '  networking.hostName = "stage1-box";' "$f" || fail "bootstrap.nix lost hostname"
  ! grep -Fq 'username =' "$f" || fail "bootstrap.nix should inherit local.username"
  grep -Fq '    boot.secureBoot = true;' "$f" || fail "bootstrap.nix lost Secure Boot flag"

  NEW_USER=bob NEW_HOST=stage1-bob SECURE_BOOT=0
  write_minimal_host amd-test
  f="$repo/hosts/amd-test/bootstrap.nix"
  grep -Fq '    boot.secureBoot = false;' "$f" || fail "bootstrap.nix did not disable Secure Boot"
)

test_minimal_summary_mentions_mode() (
  load_installer
  SELECTED_DISK=/dev/test-disk
  ESP_MIB=1024
  SWAP_GIB=0
  ROOT_FS=ext4
  NEW_USER=alice
  NEW_HOST=stage1-box
  DETECTED_PROFILE=intel-nvidia
  SECURE_BOOT=0
  lsblk() {
    case "$*" in
      *"-dnpo SIZE"*) echo 100G ;;
      *"-dnpo MODEL"*) echo Test ;;
      *"-dnpo SERIAL"*) echo test ;;
    esac
  }
  local out
  MINIMAL=1
  out=$(print_summary)
  case "$out" in
    *"Install mode: minimal stage 1"*) ;;
    *) fail "minimal summary did not mention the stage-1 mode" ;;
  esac
  MINIMAL=0
  out=$(print_summary)
  case "$out" in
    *"Install mode:"*) fail "standard summary mentioned the minimal mode" ;;
  esac
)

test_install_minimal_requires_fresh() (
  local out
  if out=$(bash "$ROOT/install.sh" --minimal 2>&1); then
    fail "install.sh --minimal without --fresh succeeded"
  fi
  case "$out" in
    *"--minimal is only supported with --fresh"*) ;;
    *) fail "install.sh --minimal gave the wrong error: $out" ;;
  esac
  out=$(bash "$ROOT/install.sh" --help) || fail "install.sh --help failed"
  case "$out" in
    *"--minimal"*) ;;
    *) fail "install.sh --help does not mention --minimal" ;;
  esac
  out=$(bash "$ROOT/scripts/repo/fresh-install.sh" --help) || fail "fresh-install.sh --help failed"
  case "$out" in
    *"--minimal"*) ;;
    *) fail "fresh-install.sh --help does not mention --minimal" ;;
  esac
)

tests=(
  test_decimal_answers
  test_cleanup_success_is_idempotent
  test_cleanup_failure_keeps_flags
  test_exit_status_is_preserved
  test_final_disk_guard
  test_partition_lock_order
  test_secure_boot_verification
  test_boot_fallback_backup_and_copy_failure
  test_generated_host_uses_local_defaults
  test_set_local_username
  test_set_local_identity
  test_identity_prompts
  test_generated_hardware_hardens_boot
  test_format_generated_host_targets_host_files
  test_default_username_is_valid
  test_minimal_bootstrap_host
  test_minimal_summary_mentions_mode
  test_install_minimal_requires_fresh
)
for test_name in "${tests[@]}"; do
  if "$test_name"; then
    echo "ok: $test_name"
  else
    failures=$((failures + 1))
  fi
done

[ "$failures" -eq 0 ] || {
  echo "$failures fresh-install regression test(s) failed" >&2
  exit 1
}
echo "All fresh-install regression tests passed."
