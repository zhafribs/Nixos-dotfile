#!/usr/bin/env bash
# Instant upload of files saved/closed in ~/ProtonDrive.
# Runs alongside the periodic bisync, sharing one lock so both never write
# to the remote at the same time.
set -euo pipefail

dir="$HOME/ProtonDrive"
state="$HOME/.local/state/proton-drive"
lock="${XDG_RUNTIME_DIR:-/tmp}/proton-drive.lock"

mkdir -p "$dir" "$state"

# Wait until the remote has been configured by the setup popup.
until rclone listremotes 2>/dev/null | grep -qx 'proton:'; do
  sleep 5
done

inotifywait -m -r \
  -e close_write,moved_to \
  --format '%w%f' \
  --exclude '(^|/)(~\$|\.~lock\.|\.goutputstream-|.*\.partial$|.*\.conflict[0-9]+$|.*\.sw[px]$)' \
  "$dir" |
while IFS= read -r file; do
  [ -f "$file" ] || continue

  sleep 2

  rel="${file#"$dir"/}"
  [ -n "$rel" ] || continue

  case "$rel" in
    *$'\n'*) continue ;;
  esac

  flock -w 1800 "$lock" \
    rclone copyto "$file" "proton:$rel" \
      --update \
      --protondrive-replace-existing-draft=true \
      --tpslimit 4 \
      --log-file "$state/upload.log" \
      --log-level INFO || true
done
