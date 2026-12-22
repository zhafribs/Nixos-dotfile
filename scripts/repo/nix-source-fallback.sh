#!/usr/bin/env bash
# Import GNU source tarballs that failed to download from ftpmirror.gnu.org.
#
# Usage:
#   nix build ... > /tmp/build.log 2>&1 || true
#   scripts/repo/nix-source-fallback.sh /tmp/build.log
#   nix build ...
#
# The script tries ftp.gnu.org, kernel.org and edge.kernel.org, then adds each
# file to the Nix store with its real hash. Nix will use the store paths on the
# next build instead of the broken mirror redirect.
set -euo pipefail

log=${1:-}
if [[ -z $log || ! -f $log ]]; then
  echo "usage: $0 <nix-build-log>" >&2
  exit 2
fi

mirrors=(
  "https://mirrors.kernel.org/gnu"
  "https://mirrors.edge.kernel.org/gnu"
  "https://ftp.gnu.org/gnu"
)

mapfile -t urls < <(
  grep -oE 'https://ftpmirror\.gnu\.org/[^'"'"']+' "$log" | sort -u
)

if ((${#urls[@]} == 0)); then
  echo "No ftpmirror.gnu.org URLs found in $log"
  exit 0
fi

fail=0
tmpdir=""
cleanup() {
  if [ -n "$tmpdir" ]; then
    rm -rf -- "$tmpdir"
  fi
}
trap cleanup EXIT
for url in "${urls[@]}"; do
  rel=${url#https://ftpmirror.gnu.org/}
  name=$(basename "$rel")
  existing=$(find /nix/store -maxdepth 1 -name "*-$name" -size +0c -print -quit)
  if [[ -n $existing ]]; then
    echo "OK   $name -> $existing (already present)"
    continue
  fi
  ok=0
  tmpdir=$(mktemp -d)
  tmp="$tmpdir/$name"
  for mirror in "${mirrors[@]}"; do
    if curl -L --fail --retry 2 --max-time 120 -o "$tmp" "$mirror/$rel" 2>/dev/null; then
      if path=$(nix-store --add-fixed sha256 "$tmp"); then
        echo "OK   $name -> $path"
        ok=1
      fi
      break
    fi
  done
  rm -rf -- "$tmpdir"
  tmpdir=""
  if ((ok == 0)); then
    echo "FAIL $name (tried ${#mirrors[@]} mirrors)" >&2
    fail=1
  fi
done

exit "$fail"
