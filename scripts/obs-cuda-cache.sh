#!/usr/bin/env bash
# Save a small binary cache of ONLY the custom CUDA ONNX Runtime + OBS
# plugins. The full closure is copied locally, then pruned; CUDA/cuDNN, OBS
# and the compiler libs come from cache.nixos.org/cache.nixos-cuda.org.
# `fetch` prefers the public GitHub release in zhafribs/obs-cuda-cache and
# falls back to the old Google Drive copy. Same flake commit/nixpkgs required.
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
    echo "publish: gh release create obs-cuda-cache-<rev> obs-cuda-cache.tar.gz --repo zhafribs/obs-cuda-cache"
    echo "CUDA/cuDNN are excluded; the new PC gets them from"
    echo "cache.nixos-cuda.org, which activate.sh passes on the first switch."
    ;;
  fetch)
    # Primary: public GitHub release (the dotfiles repo is private).
    gh_url='https://github.com/zhafribs/obs-cuda-cache/releases/download/obs-cuda-cache-61ee68f/obs-cuda-cache.tar.gz'
    gh_hash='2ceefe16fd57aa26ff20ec7b1b3008d40afefaf0d61807e2aeb6b704293c1a26'
    # Fallback: the original Google Drive copy.
    drive_url='https://drive.usercontent.google.com/download?id=1BQKZY1ofs5VDZuCOdVHcEnSdr8o1Soa7&export=download&confirm=t'
    drive_hash='efb8a0025d449ae1fb5151bdb24cf4b6935e5bf69ed944162572257a41cdd66f'

    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT

    try_cache() {
      local label="$1" url="$2" hash="$3"
      echo "downloading the 279 MB cache from $label..."
      if ! curl -L --fail --retry 2 -o "$tmp/obs-cuda-cache.tar.gz" "$url"; then
        echo "$label download failed." >&2
        return 1
      fi
      if ! echo "$hash  $tmp/obs-cuda-cache.tar.gz" | sha256sum -c -; then
        echo "$label checksum failed." >&2
        rm -f "$tmp/obs-cuda-cache.tar.gz"
        return 1
      fi
    }

    if ! try_cache "GitHub Releases" "$gh_url" "$gh_hash"; then
      echo "GitHub cache unavailable; trying the Google Drive fallback." >&2
      try_cache "Google Drive" "$drive_url" "$drive_hash"
    fi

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
