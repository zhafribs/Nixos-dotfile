#!/usr/bin/env bash
# Collect the previous boot's logs to diagnose a freeze/crash.
# After a freeze and reboot, run: freeze-report
set -euo pipefail

out="$HOME/freeze-report-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$out"

# Previous boot (-1); if there is none, fall back to the current boot.
prev=(-b -1)
if ! journalctl -b -1 -n 1 --no-pager >/dev/null 2>&1; then
  echo "No previous boot in the journal; reporting the current boot instead." >&2
  prev=(-b 0)
fi

journalctl --list-boots --no-pager >"$out/boots.txt" 2>&1 || true
journalctl "${prev[@]}" -k --no-pager >"$out/kernel.log" 2>&1 || true
journalctl "${prev[@]}" --no-pager >"$out/full.log" 2>&1 || true
if [ -r /var/log/freeze-heartbeat.log ]; then
  tail -n 2000 /var/log/freeze-heartbeat.log >"$out/heartbeat.log" 2>/dev/null || true
fi
dmesg >"$out/current-dmesg.log" 2>&1 || true
systemctl --failed --no-pager >"$out/failed-units.txt" 2>&1 || true

{
  echo "=== boot ==="
  cat "$out/boots.txt"
  echo
  echo "=== failed units ==="
  cat "$out/failed-units.txt"
  echo
  echo "=== suspicious kernel/journal lines ==="
  grep -iE 'panic|oops|BUG:|WARNING:|lockup|watchdog|Xid|NVRM|GPU|amdgpu|i915|nouveau|Out of memory|oom-kill|blocked for more than|hung|thermal|throttl|AER|MCE|EDAC|I/O error|nvme.*error|reset|segfault' \
    "$out/kernel.log" "$out/full.log" | tail -n 300 || true
  if [ -r "$out/heartbeat.log" ]; then
    echo
    echo "=== heartbeat tail ==="
    tail -n 40 "$out/heartbeat.log"
  fi
} >"$out/summary.txt"

echo "Freeze report written to: $out"
echo "  summary.txt  - start here"
echo "  kernel.log   - previous boot kernel log"
echo "  full.log     - previous boot journal"
if [ -r "$out/heartbeat.log" ]; then
  echo "  heartbeat.log - last 2000 heartbeat samples before the report"
fi
echo "  current-dmesg.log, boots.txt, failed-units.txt"
