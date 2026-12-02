#!/usr/bin/env bash
# Run a niri layout action, then re-run focus-follows-mouse under the current
# pointer position.
#
# niri only evaluates focus-follows-mouse on real pointer motion, and the
# Wayland virtual-pointer protocol is ignored for it. ydotool injects through
# uinput, which niri treats as a real mouse: a 1px move and back is enough,
# net cursor movement is zero.
set -euo pipefail

niri msg action "$@"
sleep 0.12
ydotool mousemove -x 1 -y 0
ydotool mousemove -x -1 -y 0
