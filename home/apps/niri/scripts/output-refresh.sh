#!/usr/bin/env bash
# Pick the highest refresh rate for each monitor's current resolution.
#
# Niri defaults to the monitor's "preferred" mode, and many 75 Hz monitors
# still report 60 Hz as preferred. This script asks niri for the available
# modes and switches to the fastest one at the same resolution.
#
# Run without arguments to apply once. Run with --watch to apply at startup and
# again whenever outputs change or the niri config reloads.
set -euo pipefail

wait_for_niri() {
  for _ in $(seq 1 20); do
    niri msg -j outputs >/dev/null 2>&1 && return 0
    sleep 0.5
  done
}

apply_refresh() {
  python3 - <<'PY'
import json
import subprocess
import sys

try:
    raw = subprocess.check_output(["niri", "msg", "-j", "outputs"], text=True)
    outputs = json.loads(raw)
except Exception:
    sys.exit(0)

for name, info in outputs.items():
    modes = info.get("modes") or []
    if not modes or info.get("is_custom_mode"):
        continue

    index = info.get("current_mode", 0)
    if not isinstance(index, int) or not 0 <= index < len(modes):
        index = next((i for i, m in enumerate(modes) if m.get("is_preferred")), 0)
    current = modes[index]

    same_res = [
        m for m in modes
        if m["width"] == current["width"] and m["height"] == current["height"]
    ]
    if not same_res:
        continue

    best = max(same_res, key=lambda m: m["refresh_rate"])
    if best["refresh_rate"] <= current["refresh_rate"]:
        continue

    hz = f'{best["refresh_rate"] / 1000:.3f}'
    mode = f'{best["width"]}x{best["height"]}@{hz}'
    subprocess.run(["niri", "msg", "output", name, "mode", mode], check=False)
PY
}

wait_for_niri
apply_refresh

if [ "${1:-}" = "--watch" ]; then
  niri msg --json event-stream | while IFS= read -r line; do
    case "$line" in
      *'"OutputsChanged"'* | *'"ConfigLoaded"'*) apply_refresh ;;
    esac
  done
fi
