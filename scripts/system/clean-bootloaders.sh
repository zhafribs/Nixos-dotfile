#!/usr/bin/env bash
# Remove bootloaders that predate Limine from the ESP and the firmware, so
# every boot path (entry, fallback file, F11 menu) ends in Limine.
#
#   sudo bash scripts/system/clean-bootloaders.sh                          # dry run
#   sudo bash scripts/system/clean-bootloaders.sh --apply                  # GRUB only
#   sudo bash scripts/system/clean-bootloaders.sh --apply --remove-systemd-boot
#
# activate.sh runs this with --apply --remove-systemd-boot --quiet from
# Limine's install hook, so the old loaders disappear on the next rebuild.
#
# Every action is printed first. The fallback file \EFI\BOOT\BOOTX64.EFI is
# copied to <file>.bak-<date> before Limine replaces it. Nothing is removed
# unless /EFI/limine/BOOTX64.EFI already exists.
set -euo pipefail

APPLY=0
REMOVE_SDBOOT=0
QUIET=0
ESP="${ESP_DIR:-/boot}"
EFIBOOTMGR="${EFIBOOTMGR:-efibootmgr}"

usage() {
  cat <<'EOF'
Usage: clean-bootloaders.sh [--apply] [--remove-systemd-boot] [--quiet]

  (no option)            show what would change, change nothing
  --apply                perform the changes (root required)
  --remove-systemd-boot  also remove systemd-boot files and its firmware entry
  --quiet                only print errors (used by activate.sh)
  -h, --help             show this help
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

say() {
  [ "$QUIET" = 1 ] || echo "$@"
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --apply) APPLY=1 ;;
    --remove-systemd-boot) REMOVE_SDBOOT=1 ;;
    --quiet) QUIET=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *) die "unknown option '$1' (try --help)" ;;
  esac
  shift
done

if [ "$APPLY" = 1 ] && [ "$(id -u)" -ne 0 ]; then
  die "run with sudo (or pass --help for a dry run)"
fi
if [ "$(id -u)" -ne 0 ] && [ "$ESP" = /boot ]; then
  die "reading $ESP needs root; run with sudo, or set ESP_DIR for a test"
fi
command -v "$EFIBOOTMGR" >/dev/null 2>&1 || die "$EFIBOOTMGR not found"

first_existing() {
  local p
  for p in "$@"; do
    if [ -e "$p" ]; then
      printf '%s\n' "$p"
      return 0
    fi
  done
  return 1
}

run() {
  if [ "$APPLY" = 1 ]; then
    "$@"
  else
    printf 'would run:'
    printf ' %q' "$@"
    printf '\n'
  fi
}

limine=$(first_existing "$ESP/EFI/limine/BOOTX64.EFI" "$ESP/efi/limine/BOOTX64.EFI") ||
  die "Limine is not installed at $ESP/EFI/limine/BOOTX64.EFI; refusing to remove anything"

efi_output=$("$EFIBOOTMGR" -v) || die "efibootmgr failed; refusing to change the boot order"

# The firmware can hold several "Limine" entries (one per disk). Only the one
# on this ESP may win; the others, e.g. CachyOS on another ESP, stay behind it.
# Read PARTUUID from findmnt (kernel sysfs uevent) rather than lsblk, which
# returns nothing inside the nixos-install chroot where /run/udev is empty.
esp_partuuid=$(findmnt -no PARTUUID "$ESP" 2>/dev/null | head -1 | tr -d '[:space:]') || true
if [ -z "$esp_partuuid" ]; then
  esp_dev=$(findmnt -no SOURCE "$ESP" 2>/dev/null || printf '%s' "$ESP")
  die "cannot read the PARTUUID of $esp_dev"
fi
esp_partuuid=${esp_partuuid,,}

limine_id=""
grub_ids=()
systemd_ids=()
order=()

while IFS= read -r line; do
  if [[ $line =~ ^Boot([0-9A-Fa-f]{4})(\*)?[[:space:]]+(.*)$ ]]; then
    id=${BASH_REMATCH[1]^^}
    rest=${BASH_REMATCH[3]}
    label=${rest%%$'\t'*}
    path=${rest#*$'\t'}
    [ "$path" = "$rest" ] && path=""
    lower="${path,,}"

    # Only the Limine whose file is on this ESP may win.
    if [ "$label" = "Limine" ] && [ -z "$limine_id" ]; then
      if [[ ${path,,} == *"gpt,$esp_partuuid"* ]]; then
        limine_id=$id
      else
        say "ignore Boot$id: Limine on another disk"
      fi
    elif [[ $lower == *grub* || $lower == *'\efi\nixos\'* || $lower == *'/efi/nixos/'* ]]; then
      if [[ $lower == *"gpt,$esp_partuuid"* ]]; then
        grub_ids+=("$id")
      else
        say "ignore Boot$id: GRUB on another disk"
      fi
    elif [[ $lower == *systemd* || $label = "Linux Boot Manager" ]]; then
      if [[ $lower == *"gpt,$esp_partuuid"* ]]; then
        systemd_ids+=("$id")
      else
        say "ignore Boot$id: systemd-boot on another disk"
      fi
    fi
  fi
done <<<"$efi_output"

order_line=$(printf '%s\n' "$efi_output" | grep -m1 '^BootOrder:' || true)
if [ -n "$order_line" ]; then
  IFS=',' read -r -a order <<<"${order_line#BootOrder: }"
fi

[ -n "$limine_id" ] || die "no firmware 'Limine' entry points at the $ESP partition; refusing to remove anything"
say "Limine entry: Boot$limine_id"

# --------------------------------------------------- fallback boot file ----
fallback=$(first_existing \
  "$ESP/EFI/BOOT/BOOTX64.EFI" \
  "$ESP/efi/boot/BOOTX64.EFI" \
  "$ESP/EFI/Boot/BOOTX64.EFI" || true)
fallback_kind=none
if [ -n "$fallback" ]; then
  if grep -aqi 'limine' "$fallback"; then
    fallback_kind=limine
  elif grep -aqi 'grub' "$fallback"; then
    fallback_kind=grub
  elif grep -aqi 'systemd' "$fallback"; then
    fallback_kind=systemd-boot
  else
    fallback_kind=unknown
  fi
fi
say "fallback file: ${fallback:-missing} ($fallback_kind)"

if [ -n "$fallback" ] && cmp -s "$fallback" "$limine"; then
  say "fallback already is Limine; nothing to replace"
else
  if [ -n "$fallback" ]; then
    backup="$fallback.bak-$(date +%Y%m%d-%H%M%S)"
    if [ "$APPLY" = 1 ]; then
      for old in "$fallback".bak-*; do
        [ -e "$old" ] && run rm -f -- "$old"
      done
    fi
    say "back up $fallback -> $backup"
    run cp -a "$fallback" "$backup"
  fi
  target="${fallback:-$ESP/EFI/BOOT/BOOTX64.EFI}"
  say "install Limine as the fallback: $target"
  run mkdir -p "$(dirname "$target")"
  run cp -a "$limine" "$target"
fi

# ------------------------------------------------------- GRUB leftovers ----
for dir in "$ESP/grub" "$ESP/EFI/nixos" "$ESP/efi/nixos"; do
  [ -d "$dir" ] || continue
  if find "$dir" -maxdepth 1 -iname 'grub*' | grep -q .; then
    say "remove GRUB directory $dir"
    run rm -rf "$dir"
  else
    say "leave $dir (no GRUB files found)"
  fi
done

for id in "${grub_ids[@]}"; do
  say "remove firmware entry Boot$id (GRUB)"
  if [ "$APPLY" = 1 ]; then
    "$EFIBOOTMGR" -b "$id" -B >/dev/null
  else
    echo "would run: $EFIBOOTMGR -b $id -B"
  fi
done

# -------------------------------------------------- systemd-boot leftovers ----
if [ "$REMOVE_SDBOOT" = 1 ]; then
  for path in "$ESP/EFI/systemd" "$ESP/efi/systemd" "$ESP/loader"; do
    [ -e "$path" ] || continue
    say "remove systemd-boot path $path"
    run rm -rf "$path"
  done
  for id in "${systemd_ids[@]}"; do
    say "remove firmware entry Boot$id (systemd-boot)"
    # Do not remove an entry that was already removed above.
    if [[ " ${grub_ids[*]} " == *" $id "* ]]; then continue; fi
    if [ "$APPLY" = 1 ]; then
      "$EFIBOOTMGR" -b "$id" -B >/dev/null
    else
      echo "would run: $EFIBOOTMGR -b $id -B"
    fi
  done
fi

# ------------------------------------------------------------ boot order ----
if [ "${order[0]:-}" != "$limine_id" ]; then
  new_order=("$limine_id")
  for id in "${order[@]}"; do
    [ "$id" = "$limine_id" ] && continue
    if [ "$REMOVE_SDBOOT" = 1 ] && [[ " ${systemd_ids[*]} " == *" $id "* ]]; then continue; fi
    if [[ " ${grub_ids[*]} " == *" $id "* ]]; then continue; fi
    new_order+=("$id")
  done
  joined=$(IFS=,; echo "${new_order[*]}")
  say "set BootOrder to $joined"
  if [ "$APPLY" = 1 ]; then
    "$EFIBOOTMGR" -o "$joined" >/dev/null
  else
    echo "would run: $EFIBOOTMGR -o $joined"
  fi
else
  say "Limine is already first in BootOrder"
fi

if [ "$APPLY" = 1 ] && [ "$QUIET" = 0 ]; then
  echo
  "$EFIBOOTMGR" -v
fi
say "done"
