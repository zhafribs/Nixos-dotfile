#!/usr/bin/env bash
# Configure the Proton Drive rclone remote and add ~/ProtonDrive to Dolphin Places.
#
#   bash ~/nixos-btw/scripts/proton-drive-setup.sh
#
# The Proton credentials are stored obscured in ~/.config/rclone/rclone.conf
# (outside this repo). Everything else is in ~/nixos-btw.
set -euo pipefail

remote="${1:-proton}"
default_email="zhafrisbs@proton.me"

email="$(zenity --entry \
  --title="Proton Drive" \
  --text="Proton email:" \
  --entry-text="$default_email")" || {
  echo "Cancelled." >&2
  exit 1
}

if [ -z "$email" ]; then
  zenity --error --text="Email is empty."
  exit 1
fi

pass="$(zenity --password --title="Proton Drive — $email")" || {
  echo "Cancelled." >&2
  exit 1
}

if [ -z "$pass" ]; then
  zenity --error --text="Password is empty."
  exit 1
fi

code="$(zenity --entry \
  --title="Proton Drive — 2FA" \
  --text="2FA code (leave empty if not enabled):" || true)"

args=("username=$email" "password=$pass")
if [ -n "${code:-}" ]; then
  args+=("2fa=$code")
fi

if rclone listremotes 2>/dev/null | grep -qx "$remote:"; then
  rclone config update "$remote" "${args[@]}" --obscure --non-interactive
else
  rclone config create "$remote" protondrive "${args[@]}" --obscure --non-interactive
fi

mkdir -p "$HOME/ProtonDrive"

# Add the Places entry if it is missing.
place_file="$HOME/.local/share/user-places.xbel"
mkdir -p "$(dirname "$place_file")"

if [ ! -f "$place_file" ]; then
  cat >"$place_file" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE xbel>
<xbel xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks" xmlns:kdepriv="http://www.kde.org/kdepriv" xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info">
</xbel>
EOF
fi

if ! grep -Fq "file://$HOME/ProtonDrive" "$place_file"; then
  snippet="$(cat <<EOF
 <bookmark href="file://$HOME/ProtonDrive">
  <title>ProtonDrive</title>
  <info>
   <metadata owner="http://freedesktop.org">
    <bookmark:icon name="folder-cloud"/>
   </metadata>
   <metadata owner="http://www.kde.org">
    <ID>proton-drive</ID>
    <isSystemItem>false</isSystemItem>
   </metadata>
  </info>
 </bookmark>
EOF
)"
  tmp="$(mktemp)"
  awk -v snippet="$snippet" '/<\/xbel>/{print snippet} {print}' "$place_file" >"$tmp"
  mv "$tmp" "$place_file"
fi

if rclone lsd "$remote:" >/dev/null 2>&1; then
  zenity --info --text="Proton Drive remote '$remote' is configured.

~/ProtonDrive is in Dolphin Places.
Initial sync starts automatically; keep this laptop online."
else
  zenity --error --text="rclone could not log in to Proton Drive.

Check the email/password/2FA, and make sure the drive encryption keys were
created by logging in once via the browser."
  exit 1
fi
