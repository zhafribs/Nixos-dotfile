#!/usr/bin/env bash
# Load the declarative Noctalia config by discarding the runtime Settings
# state (it takes priority over ~/.config/noctalia/config.toml).
# A timestamped backup is kept next to settings.toml.
set -euo pipefail

state="${XDG_STATE_HOME:-$HOME/.local/state}/noctalia"
wallpaper="/etc/wallpapers/current.jpg"

if [ ! -f "$wallpaper" ]; then
  echo "WARNING: $wallpaper is missing."
  echo "Run the NixOS switch first (it adds /share/noctalia to the system profile)."
fi

# Stop the systemd-owned shell first so it cannot write the old state back.
systemctl --user stop noctalia.service

if [ -f "$state/settings.toml" ]; then
  ts="$(date +%Y%m%d-%H%M%S)"
  mv "$state/settings.toml" "$state/settings.toml.bak-$ts"
  echo "Backed up Noctalia settings.toml -> settings.toml.bak-$ts"
fi

systemctl --user start noctalia.service
echo "Noctalia restarted with the declarative config."
