#!/usr/bin/env bash
# Focused regressions for destructive installer, boot, and runtime paths.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

python3 scripts/repo/rebuild-output.py --self-test
python3 tests/boot-regressions.py
bash tests/fresh-install-regressions.sh
bash tests/home-runtime.sh
python3 tests/home-phonebox.py
python3 tests/network-tailscale.py
python3 tests/greeter-config.py
python3 tests/desktop-compress.py
python3 scripts/desktop/niri-output-save --self-test
bash scripts/desktop/ytmp3 --self-test
python3 scripts/desktop/ytmp3-names --self-test
python3 scripts/system/proton-sync-clean-lock --self-test
python3 tests/mc888-tui.py
python3 tests/aw1000-tui.py
