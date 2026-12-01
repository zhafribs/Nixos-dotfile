#!/usr/bin/env bash
# Full two-way Proton Drive sync (rclone bisync).
# Runs at login and every 15 minutes via systemd user units.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="$HOME/ProtonDrive"
state="$HOME/.local/state/proton-drive"
lock="${XDG_RUNTIME_DIR:-/tmp}/proton-drive.lock"
remote="proton"

mkdir -p "$dir" "$state"

if ! rclone listremotes 2>/dev/null | grep -qx "$remote:"; then
  "$repo/scripts/proton-drive-setup.sh"
fi

rclone listremotes 2>/dev/null | grep -qx "$remote:" || exit 1

common=(
  bisync "$remote:" "$dir"
  --resilient
  --recover
  --max-lock 2m
  --conflict-resolve newer
  --conflict-loser num
  --conflict-suffix conflict
  --modify-window 1s
  --protondrive-replace-existing-draft=true
  --tpslimit 10
  --checkers 6
  --exclude '~$*'
  --exclude '**/~$*'
  --exclude '.~lock.*'
  --exclude '**/.~lock.*'
  --exclude '.goutputstream-*'
  --exclude '**/.goutputstream-*'
  --exclude '*.partial'
  --exclude '**/*.partial'
  --exclude '*.swp'
  --exclude '**/*.swp'
  --exclude '*.swx'
  --exclude '**/*.swx'
  --log-file "$state/bisync.log"
  --log-level INFO
)

if [ ! -f "$state/initialized" ]; then
  flock -w 3600 "$lock" rclone "${common[@]}" --resync --resync-mode newer
  touch "$state/initialized"
else
  flock -w 3600 "$lock" rclone "${common[@]}"
fi
