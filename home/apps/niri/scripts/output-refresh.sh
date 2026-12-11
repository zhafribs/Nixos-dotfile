#!/usr/bin/env bash
# Set every monitor to the highest refresh rate available at its current
# resolution. Uses Niri IPC under Niri and wlr-randr under Umbriel/other
# wlroots compositors.
set -euo pipefail

have_niri() {
  command -v niri >/dev/null 2>&1 && niri msg -j outputs >/dev/null 2>&1
}

have_wlr() {
  command -v wlr-randr >/dev/null 2>&1 && wlr-randr --json >/dev/null 2>&1
}

wait_for() {
  local probe=$1
  for _ in $(seq 1 20); do
    if "$probe"; then return 0; fi
    sleep 0.5
  done
  return 1
}

apply_niri() {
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

apply_wlr() {
  python3 - <<'PY'
import json
import subprocess
import sys

try:
    raw = subprocess.check_output(["wlr-randr", "--json"], text=True)
    outputs = json.loads(raw)
except Exception:
    sys.exit(0)

for output in outputs:
    if not output.get("enabled"):
        continue

    modes = output.get("modes") or []
    current = next((m for m in modes if m.get("current")), None)
    if current is None:
        current = next((m for m in modes if m.get("preferred")), None)
    if current is None:
        continue

    same_res = [
        m for m in modes
        if m["width"] == current["width"] and m["height"] == current["height"]
    ]
    if not same_res:
        continue

    best = max(same_res, key=lambda m: m["refresh"])
    if best["refresh"] <= current["refresh"]:
        continue

    mode = f'{best["width"]}x{best["height"]}@{best["refresh"]:.3f}Hz'
    subprocess.run(
        ["wlr-randr", "--output", output["name"], "--mode", mode],
        check=False,
    )
PY
}

session="${XDG_CURRENT_DESKTOP:-}"
if [ -n "${NIRI_SOCKET:-}" ] || [[ $session == *[Nn]iri* ]]; then
  wait_for have_niri || exit 0
  apply_niri
  if [ "${1:-}" = "--watch" ]; then
    niri msg --json event-stream | while IFS= read -r line; do
      case "$line" in
        *'"OutputsChanged"'* | *'"ConfigLoaded"'*) apply_niri ;;
      esac
    done
  fi
else
  wait_for have_wlr || exit 0
  apply_wlr
fi
