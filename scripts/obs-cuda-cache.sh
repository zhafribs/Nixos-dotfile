#!/usr/bin/env bash
# Save a small private binary cache of ONLY the custom CUDA ONNX Runtime +
# OBS plugins. The full closure is copied locally, then pruned; CUDA/cuDNN,
# OBS and the compiler libs come from cache.nixos.org/cache.nixos-cuda.org.
# The upload is ~400 MB, not ~5 GB. Same flake commit/nixpkgs is required.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO"
HOST="${OBS_CACHE_HOST:-$(cat "$REPO/current-host" 2>/dev/null || echo intel-nvidia)}"
DIR="${OBS_CACHE_DIR:-$HOME/obs-cuda-cache}"

plugins() {
  nix eval --json ".#nixosConfigurations.$HOST.config.programs.obs-studio.plugins" \
    --apply 'ps: map (p: p.outPath) (builtins.filter (p: builtins.elem (p.pname or "") ["obs-backgroundremoval" "obs-ai-matting"]) ps)' |
    python3 -c 'import json,sys; print("\n".join(json.load(sys.stdin)))'
}

ort_paths() {
  local p
  for p in "$@"; do nix-store -q --references "$p"; done |
    grep 'onnxruntime-' | sort -u
}

case "${1:-}" in
  save)
    dir="${2:-$DIR}"
    tmp="$dir.tmp"
    rm -rf "$tmp"
    mkdir -p "$tmp"
    mapfile -t p < <(plugins)
    ((${#p[@]})) || { echo "no background plugins found for host $HOST" >&2; exit 1; }
    mapfile -t o < <(ort_paths "${p[@]}")
    ((${#o[@]})) || { echo "could not find the ONNX Runtime reference" >&2; exit 1; }
    all=("${p[@]}" "${o[@]}")
    printf 'host=%s\npaths:\n' "$HOST"
    printf '  %s\n' "${all[@]}"
    echo "copying full closure locally (temporary, not uploaded)..."
    nix copy --to "file://$tmp" "${all[@]}"

    # Keep only the custom ORT/plugin narinfo + NARs.
    keep_hashes=()
    for path in "${all[@]}"; do keep_hashes+=("$(basename "$path" | cut -c1-32)"); done
    for f in "$tmp"/*.narinfo; do
      h="$(basename "$f" .narinfo)"
      if ! printf '%s\n' "${keep_hashes[@]}" | grep -qx "$h"; then rm -f "$f"; fi
    done
    keep_urls=()
    for h in "${keep_hashes[@]}"; do
      url="$(sed -n 's/^URL: //p' "$tmp/$h.narinfo" | head -1)"
      [ -n "$url" ] && keep_urls+=("$url")
    done
    if [ -d "$tmp/nar" ]; then
      find "$tmp/nar" -type f | while read -r f; do
        rel="nar/$(basename "$f")"
        if ! printf '%s\n' "${keep_urls[@]}" | grep -qx "$rel"; then rm -f "$f"; fi
      done
    fi
    rm -rf "$dir"
    mv "$tmp" "$dir"
    printf '%s\n' "${all[@]}" >"$dir/paths.txt"
    echo
    echo "cache: $dir ($(du -sh "$dir" | cut -f1))"
    echo "upload: tar -C \"$dir\" -czf obs-cuda-cache.tar.gz ."
    echo "CUDA/cuDNN are excluded; the new PC gets them from"
    echo "cache.nixos-cuda.org, which activate.sh passes on the first switch."
    ;;
  fetch)
    # Shared cache:
    #   https://drive.google.com/file/d/1BQKZY1ofs5VDZuCOdVHcEnSdr8o1Soa7/view
    # Checksum:
    #   https://drive.google.com/file/d/1ryZHCQBEmi5VtuWK_twt7X0cv12yiLL4/view
    url='https://drive.usercontent.google.com/download?id=1BQKZY1ofs5VDZuCOdVHcEnSdr8o1Soa7&export=download&confirm=t'
    hash='efb8a0025d449ae1fb5151bdb24cf4b6935e5bf69ed944162572257a41cdd66f'
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    echo "downloading the 279 MB cache from Google Drive..."
    curl -L --fail --retry 2 -o "$tmp/obs-cuda-cache.tar.gz" "$url"
    echo "$hash  $tmp/obs-cuda-cache.tar.gz" | sha256sum -c -
    rm -rf "$DIR"
    mkdir -p "$DIR"
    tar -xzf "$tmp/obs-cuda-cache.tar.gz" -C "$DIR"
    echo "cache: $DIR"
    echo "run activate.sh next"
    ;;
  restore)
    dir="${2:-$DIR}"
    [[ -f "$dir/paths.txt" ]] || { echo "$dir/paths.txt not found" >&2; exit 1; }
    echo "cache ready at $dir"
    echo "place/extract it at ~/obs-cuda-cache, then run activate.sh"
    ;;
  size)
    mapfile -t p < <(plugins)
    mapfile -t o < <(ort_paths "${p[@]}")
    nix path-info --size "${p[@]}" "${o[@]}" 2>/dev/null |
      awk '{s+=$2} END {printf "custom paths (CUDA excluded): %.0f MB\n", s/1e6}'
    ;;
  *)
    echo "usage: $0 {save [dir]|fetch|restore <cache-dir>|size}" >&2
    exit 1
    ;;
esac
