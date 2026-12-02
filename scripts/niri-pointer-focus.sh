#!/usr/bin/env bash
# Run a niri action, then nudge the pointer 1px so niri re-runs
# focus-follows-mouse at its current position (niri only reacts to mouse
# motion, not to layout changes).
set -euo pipefail

niri msg action "$@"
sleep 0.1
wlrctl pointer move 1 0
wlrctl pointer move -1 0
