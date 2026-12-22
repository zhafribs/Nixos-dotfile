#!/usr/bin/env bash
# Keep the repo wallpaper and Noctalia in step.
#
#   sync-wallpaper.sh             same as --capture (also works on double-click)
#   sync-wallpaper.sh --capture   copy the image Noctalia is showing into
#                                 home/apps/noctalia/wallpapers/current.jpg
#   sync-wallpaper.sh --apply     point Noctalia at the repo path
#                                 (/etc/wallpapers/current.jpg) and reapply templates
#
# A rebuild does not run this; call it when you change the wallpaper.
# A solid colour (color:#...) cannot be stored as the repo image; it is left
# alone. The script never commits or pushes; run `push` afterwards.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IMAGE="$REPO/home/apps/noctalia/wallpapers/current.jpg"
ETC="/etc/wallpapers/current.jpg"
MODE="${1:-}"
[ -n "$MODE" ] || MODE=--capture

usage() {
  echo "usage: $0 [--capture|--apply]" >&2
  exit 2
}

if ! command -v noctalia >/dev/null 2>&1; then
  echo "Noctalia is not available; skipping wallpaper sync."
  exit 0
fi

wallpaper="$(noctalia msg wallpaper-get 2>/dev/null | head -n1 || true)"
if [ -z "$wallpaper" ]; then
  echo "Noctalia is not running; skipping wallpaper sync."
  exit 0
fi
wallpaper="${wallpaper/#\~/$HOME}"

case "$wallpaper" in
  color:*)
    echo "Noctalia is using a solid colour; the repo wallpaper needs an image, so nothing was changed."
    exit 0
    ;;
esac

case "$MODE" in
  --capture)
    if [ "$wallpaper" = "$ETC" ]; then
      echo "Noctalia already uses the repo wallpaper; nothing to capture."
      exit 0
    fi

    if [ ! -f "$wallpaper" ]; then
      echo "Wallpaper '$wallpaper' is not a readable file; nothing captured." >&2
      exit 1
    fi

    mime="$(file --mime-type -b -- "$wallpaper" 2>/dev/null || true)"
    case "$mime" in
      image/*) ;;
      *)
        echo "Wallpaper '$wallpaper' is not an image; nothing captured." >&2
        exit 1
        ;;
    esac

    if [ "$wallpaper" = "$IMAGE" ]; then
      echo "The repo already has this wallpaper; nothing to capture."
      exit 0
    fi

    if ! command -v magick >/dev/null 2>&1; then
      echo "ImageMagick (magick) is required to convert the wallpaper; nothing captured." >&2
      exit 1
    fi

    tmp="$(mktemp "$IMAGE.XXXXXX")"
    trap 'rm -f -- "$tmp"' EXIT
    magick "$wallpaper" -quality 92 "jpg:$tmp"
    chmod 0644 "$tmp"
    mv -f -- "$tmp" "$IMAGE"
    trap - EXIT
    echo "Captured '$wallpaper' into home/apps/noctalia/wallpapers/current.jpg."
    echo "Run push to sync it to the laptop."
    ;;

  --apply)
    if [ ! -e "$ETC" ]; then
      echo "$ETC is missing; skipping wallpaper apply." >&2
      exit 1
    fi

    if ! noctalia msg wallpaper-set "$ETC" >/dev/null 2>&1; then
      echo "warning: could not persist $ETC (settings may be managed); the image still applies." >&2
    fi

    noctalia msg templates-apply >/dev/null 2>&1 || \
      echo "warning: could not reapply the Noctalia templates." >&2
    noctalia msg greeter-sync >/dev/null 2>&1 || true
    echo "Noctalia wallpaper and templates now use $ETC."
    ;;

  *)
    usage
    ;;
esac
