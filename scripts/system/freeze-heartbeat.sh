#!/usr/bin/env bash
# Append a lightweight system/network heartbeat for freeze diagnosis.
# Each line is flushed with sync -d so it survives a hard lockup.
set -uo pipefail

log="${1:-/var/log/freeze-heartbeat.log}"
interval="${FREEZE_HEARTBEAT_INTERVAL:-5}"
wan_host="${FREEZE_HEARTBEAT_WAN_HOST:-1.1.1.1}"

mkdir -p "$(dirname "$log")"
exec >>"$log" 2>&1

boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unknown)
printf '=== boot %s start %s kernel=%s ===\n' "$boot_id" "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$(uname -r)"

while true; do
  ts=$(date '+%Y-%m-%dT%H:%M:%S%z')
  route=$(ip route show default 2>/dev/null | head -n1 || true)
  gw=$(awk '{for (i = 1; i <= NF; i++) if ($i == "via") { print $(i + 1); exit }}' <<<"$route")
  iface=$(awk '{for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit }}' <<<"$route")
  link="?"
  if [ -n "$iface" ] && [ -r "/sys/class/net/$iface/carrier" ]; then
    link=$(cat "/sys/class/net/$iface/carrier" 2>/dev/null || echo '?')
  fi
  gw_ping=0
  if [ -n "$gw" ] && ping -n -c1 -W1 "$gw" >/dev/null 2>&1; then
    gw_ping=1
  fi
  wan_ping=0
  if ping -n -c1 -W1 "$wan_host" >/dev/null 2>&1; then
    wan_ping=1
  fi
  load=$(awk '{print $1 "/" $2 "/" $3}' /proc/loadavg 2>/dev/null || echo '?')
  mem_mb=$(awk '/^MemAvailable:/ {printf "%d", $2 / 1024}' /proc/meminfo 2>/dev/null || echo '?')
  top=$(ps -eo comm=,%cpu=,rss= --sort=-%cpu 2>/dev/null | awk 'NR > 1 && NR <= 4 {gsub(/ /, "_", $1); printf "%s%s(%s%%/%sKB)", sep, $1, $2, $3; sep = ";"}')
  printf '%s iface=%s link=%s gw=%s wan=%s load=%s memfree=%sMB top=%s\n' \
    "$ts" "${iface:-none}" "$link" "$gw_ping" "$wan_ping" "$load" "$mem_mb" "${top:-none}"
  sync -d "$log" 2>/dev/null || sync
  sleep "$interval"
done
