#!/usr/bin/env bash
# Reload the declarative Noctalia config by pruning only conflicting runtime
# overrides (wallpaper selections, greeter sync, plugin settings); other local
# state such as bars, widgets, and lockscreen layout is preserved.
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
  cp -p "$state/settings.toml" "$state/settings.toml.bak-$ts"
  echo "Backed up Noctalia settings.toml -> settings.toml.bak-$ts"

  python3 - "$state/settings.toml" <<'PY'
import os
import re
import sys
import tempfile
from pathlib import Path

path = Path(sys.argv[1])
# Home Manager links settings.toml into the repo; write through the link
# instead of replacing the symlink with a regular file.
if path.is_symlink():
    path = path.resolve()
text = path.read_text(encoding="utf-8")
chunks = []
header = None
lines = []
for line in text.splitlines(keepends=True):
    if re.match(r"^\s*\[", line):
        if lines:
            chunks.append((header, "".join(lines)))
        header = line.strip()
        lines = [line]
    else:
        lines.append(line)
if lines:
    chunks.append((header, "".join(lines)))


def pruned(header):
    if header is None:
        return False
    name = header.strip()[1:-1].strip()
    if name == "wallpaper" or name.startswith("wallpaper."):
        return True
    if name == "shell.greeter_sync" or name.startswith("shell.greeter_sync."):
        return True
    if name == "plugin_settings" or name.startswith("plugin_settings."):
        return True
    return False


kept = "".join(block for header, block in chunks if not pruned(header))
kept = re.sub(r"\n{3,}", "\n\n", kept).rstrip() + "\n"
fd, tmp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
tmp = Path(tmp_name)
try:
    with os.fdopen(fd, "w", encoding="utf-8") as file:
        file.write(kept)
    os.chmod(tmp, 0o644)
    os.replace(tmp, path)
finally:
    if tmp.exists():
        tmp.unlink()
PY
fi

systemctl --user start noctalia.service
echo "Noctalia restarted with the declarative config (local layout/widget state kept)."
