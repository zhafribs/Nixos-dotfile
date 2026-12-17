#!/usr/bin/env bash
# Reboot into the running kernel with fsck.mode=force fsck.repair=yes so all
# local filesystems are checked and repaired offline before they are mounted.
# Kexec skips the boot menu; the next normal reboot returns to the usual entry.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -- "$0" "$@"
fi

system="$(readlink -f /run/current-system)"
for file in init kernel initrd kernel-params; do
  if [ ! -e "$system/$file" ]; then
    echo "fsck-offline: missing $system/$file" >&2
    exit 1
  fi
done

params="$(cat "$system/kernel-params") init=$system/init fsck.mode=force fsck.repair=yes"
kexec --load "$system/kernel" --initrd="$system/initrd" --append="$params"

cleanup() {
  kexec --unload 2>/dev/null || true
}
trap cleanup INT TERM

echo "Offline fsck scheduled for the next boot."
echo "Rebooting via kexec in 5 seconds — press Ctrl+C to cancel."
sleep 5
trap - INT TERM
systemctl kexec
