#!/usr/bin/env bash
# Print the running Niri/Noctalia binaries and versions.
set -euo pipefail

for app in niri noctalia; do
  case "$app" in
    # The noctalia wrapper's comm is truncated; match the CLI path instead.
    noctalia) pid="$(pgrep -f 'noctalia$' 2>/dev/null | head -n1 || true)" ;;
    *) pid="$(pgrep -x "$app" 2>/dev/null | head -n1 || true)" ;;
  esac
  if [[ -z $pid ]]; then
    printf '%s: not running\n' "$app"
    continue
  fi

  printf '%s: pid %s\n' "$app" "$pid"

  exe="$(readlink -f "/proc/$pid/exe" 2>/dev/null || true)"
  if [[ -n $exe ]]; then
    printf '  exe: %s\n' "$exe"
  fi

  if command -v "$app" >/dev/null 2>&1; then
    version="$("$app" --version 2>&1 | head -n1 || true)"
    if [[ -n $version ]]; then
      printf '  version: %s\n' "$version"
    fi
  fi
done
